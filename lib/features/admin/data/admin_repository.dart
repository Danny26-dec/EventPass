import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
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

  Stream<bool> watchAccess() => _users.doc(actor).snapshots().map((snapshot) {
    final data = snapshot.data();
    return data?['role'] == 'admin' && data?['blocked'] != true;
  });

  Future<Map<String, int>> statistics() async {
    final queries = <String, Query<AdminFields>>{
      'Usuarios': _users,
      'Participantes': _users.where('role', isEqualTo: 'participant'),
      'Organizadores': _users.where('role', isEqualTo: 'organizer'),
      'Administradores': _users.where('role', isEqualTo: 'admin'),
      'Eventos': _events,
      'Reservas': _db.collectionGroup('reservations'),
    };
    final entries = await Future.wait(
      queries.entries.map(
        (entry) async =>
            MapEntry(entry.key, (await entry.value.count().get()).count ?? 0),
      ),
    );
    return Map.fromEntries(entries);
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
    String to,
  ) {
    tx.set(ref, {
      'actor': actor,
      'target': target,
      'kind': kind,
      'from': from,
      'to': to,
      'at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setBlocked(AdminRecord user, bool blocked) async {
    final ref = _db.doc(user.id);
    final audit = _audit.doc();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      if (current == null || current['role'] == 'admin') {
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

  Future<void> setAdministrator(AdminRecord user, bool grant) async {
    final ref = _db.doc(user.id);
    final audit = _audit.doc();
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      final count = (await tx.get(_guard)).data()?['count'];
      if (current == null ||
          count is! int ||
          current['blocked'] == true ||
          ref.id == actor) {
        throw const AppException('No se puede cambiar el rol de esta cuenta.');
      }
      final previous = current['role'] as String;
      if ((previous == 'admin') == grant) return;
      if (!grant && count <= 1) {
        throw const AppException('Debe quedar al menos un administrador.');
      }
      final next = grant
          ? 'admin'
          : current['previousRole'] as String? ?? 'participant';
      tx.update(ref, {
        'role': next,
        'previousRole': grant ? previous : FieldValue.delete(),
        'adminAction': audit.id,
      });
      tx.update(_guard, {
        'count': count + (grant ? 1 : -1),
        'target': ref.id,
        'action': audit.id,
      });
      _record(tx, audit, 'role', ref.id, previous, next);
    });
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
