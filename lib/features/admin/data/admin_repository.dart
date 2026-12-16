import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/session/account_role.dart';
import '../domain/admin_record.dart';

class AdminRepository {
  AdminRepository(this._db, this.actor);

  final FirebaseFirestore _db;
  final String actor;
  CollectionReference<AdminFields> get _users => _db.collection('users');
  CollectionReference<AdminFields> get _events => _db.collection('events');
  CollectionReference<AdminFields> get _audit => _db.collection('adminAudit');
  DocumentReference<AdminFields> get _guard => _db.doc('adminConfig/access');
  static const _server = GetOptions(source: Source.server);

  Stream<AdminAccess?> watchAccess() => _users.doc(actor).snapshots().asyncMap((
    snapshot,
  ) async {
    final data = snapshot.data();
    if (effectiveRole(data) != 'admin') return null;
    final config = (await _guard.get(_server)).data();
    final owner = config?['ownerUid'];
    final lead = config?['leadUid'];
    final level = data?['adminLevel'];
    if (owner is! String || lead is! String || level is! String) return null;
    return AdminAccess(level, owner, lead);
  });

  Future<Map<String, int>> statistics() async {
    final queries = <String, Query<AdminFields>>{
      'Usuarios': _users,
      'Participantes': _users.where('role', isEqualTo: 'participant'),
      'Organizadores': _users.where('role', isEqualTo: 'organizer'),

      'Eventos': _events,
      'Reservas': _db.collectionGroup('reservations'),
    };
    final entries = await Future.wait(
      queries.entries.map(
        (entry) async =>
            MapEntry(entry.key, (await entry.value.count().get()).count ?? 0),
      ),
    );
    final stats = Map<String, int>.fromEntries(entries);
    final administrators = await _users
        .where('adminLevel', whereIn: administratorLevels.toList())
        .get(_server);
    for (final account in administrators.docs) {
      final key = account.data()['role'] == 'organizer'
          ? 'Organizadores'
          : 'Participantes';
      stats.update(key, (total) => total - 1);
    }
    stats['Administradores'] = administrators.size;
    return stats;
  }

  Future<List<AdminRecord>> records(AdminSection section) async {
    final Query<AdminFields> query = switch (section) {
      AdminSection.users || AdminSection.administrators => _users,
      AdminSection.events => _events,
      AdminSection.reservations => _db.collectionGroup('reservations'),
      _ => throw ArgumentError.value(section),
    };
    final snapshot = await query.get(_server);
    return snapshot.docs
        .map((doc) => AdminRecord(doc.reference.path, doc.data()))
        .toList();
  }

  Future<List<AdminRecord>> recentActions() async {
    final snapshot = await _audit
        .orderBy('at', descending: true)
        .limit(50)
        .get(_server);
    return snapshot.docs.map((doc) => AdminRecord(doc.id, doc.data())).toList();
  }

  void _record(
    Transaction tx,
    DocumentReference<AdminFields> ref,
    String kind,
    String target,
    String from,
    String to, {
    bool dedicatedAccountConfirmed = false,
  }) {
    tx.set(ref, {
      'actor': actor,
      'target': target,
      'kind': kind,
      'from': from,
      'to': to,
      'at': FieldValue.serverTimestamp(),
      if (dedicatedAccountConfirmed) 'dedicatedAccountConfirmed': true,
    });
  }

  Future<void> setBlocked(AdminRecord user, bool blocked) async {
    final ref = _db.doc(user.id);
    final audit = _audit.doc();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current == null || effectiveRole(current) == 'admin') {
        throw const AppException(
          'Retira primero los permisos administrativos.',
        );
      }
      final wasBlocked = current['blocked'] == true;
      if (wasBlocked == blocked) return;
      tx.update(ref, {'blocked': blocked, 'adminAction': audit.id});
      _record(
        tx,
        audit,
        'block',
        ref.id,
        wasBlocked ? 'blocked' : 'active',
        blocked ? 'blocked' : 'active',
      );
    });
  }

  Future<void> setAdministrator(
    AdminRecord user,
    bool grant, {
    required bool dedicatedAccountConfirmed,
  }) async {
    final ref = _db.doc(user.id);
    final audit = _audit.doc();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      final config = (await tx.get(_guard)).data();
      final count = config?['count'];
      if (current == null ||
          count is! int ||
          current['blocked'] == true ||
          ref.id == actor) {
        throw const AppException('No se puede cambiar el rol de esta cuenta.');
      }
      final previous = current['adminLevel'] as String? ?? 'personal';
      if ((previous != 'personal') == grant) {
        throw const AppException('La cuenta cambió. Actualiza el listado.');
      }
      if (grant && !dedicatedAccountConfirmed) {
        throw const AppException(
          'Confirma que la cuenta está dedicada a la administración.',
        );
      }
      if (!grant && count <= 1) {
        throw const AppException('Debe quedar al menos un administrador.');
      }
      final next = grant
          ? (ref.id == config?['leadUid'] ? 'lead' : 'normal')
          : 'personal';
      tx.update(ref, {
        'adminLevel': grant ? next : FieldValue.delete(),
        'adminAction': audit.id,
      });
      tx.update(_guard, {
        'count': FieldValue.increment(grant ? 1 : -1),
        'target': ref.id,
        'action': audit.id,
      });
      _record(
        tx,
        audit,
        'role',
        ref.id,
        previous,
        next,
        dedicatedAccountConfirmed: grant && dedicatedAccountConfirmed,
      );
    });
  }

  Future<(int, int)> personalDataCounts(AdminRecord user) async {
    final events = await _events
        .where('organizerId', isEqualTo: user.uid)
        .count()
        .get();
    final reservations = await _db.collectionGroup('reservations').get(_server);
    return (
      events.count ?? 0,
      reservations.docs.where((entry) => entry.reference.id == user.uid).length,
    );
  }

  Future<void> moderate(AdminRecord event, String status) async {
    final ref = _db.doc(event.id);
    final audit = _audit.doc();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data()?['status'];
      if (current is! String || current != event.status) {
        throw const AppException('El evento cambió. Actualiza el listado.');
      }
      tx.update(ref, {'status': status, 'adminAction': audit.id});
      _record(tx, audit, 'event', ref.id, current, status);
    });
  }
}
