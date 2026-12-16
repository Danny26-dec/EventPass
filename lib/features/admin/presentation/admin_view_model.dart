import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../data/admin_repository.dart';
import '../domain/admin_record.dart';

class AdminViewModel extends ChangeNotifier {
  AdminViewModel(this.repository);

  final AdminRepository repository;
  AdminSection section = AdminSection.dashboard;
  Map<String, int> stats = {};
  List<AdminRecord> records = [];
  List<AdminRecord> audit = [];
  bool loading = false;
  bool saving = false;
  bool _closed = false;
  String? error;
  String search = '';
  String filter = '';
  int _request = 0;

  List<AdminRecord> get visibleRecords {
    final term = search.trim().toLowerCase();
    return records.where((record) {
      final fields = record.fields;
      final matchesFilter = switch (filter) {
        '' => true,
        'active' => !record.blocked,
        'blocked' => record.blocked,
        _ =>
          record.role == filter ||
              record.status == filter ||
              fields['category'] == filter,
      };
      return matchesFilter &&
          (term.isEmpty ||
              [
                record.id,
                fields['email'],
                fields['displayName'],
                fields['title'],
                fields['category'],
                fields['venue'],
                fields['userId'],
                fields['eventId'],
                fields['organizerId'],
              ].any(
                (value) =>
                    value?.toString().toLowerCase().contains(term) == true,
              ));
    }).toList();
  }

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setFilter(String value) {
    filter = value;
    notifyListeners();
  }

  Future<void> select(AdminSection value) async {
    section = value;
    search = '';
    filter = '';
    records = [];
    audit = [];
    await load();
  }

  Future<void> load() async {
    if (_closed) return;
    final id = ++_request;
    final selected = section;
    loading = true;
    error = null;
    notifyListeners();
    try {
      switch (selected) {
        case AdminSection.dashboard:
          final result = await repository.statistics();
          if (id == _request) stats = result;
        case AdminSection.administrators:
          final users = await repository.records(selected);
          final actions = await repository.recentActions();
          if (id == _request) {
            records = users;
            audit = actions;
          }
        case AdminSection.users:
        case AdminSection.events:
        case AdminSection.reservations:
          final result = await repository.records(selected);
          if (id == _request) records = result;
        case AdminSection.account:
          break;
      }
    } catch (failure) {
      if (id == _request) error = _message(failure);
    } finally {
      if (!_closed && id == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<String?> act(Future<void> Function() action) async {
    if (saving) return null;
    saving = true;
    notifyListeners();
    try {
      await action();
      await load();
      return null;
    } catch (failure) {
      return _message(failure);
    } finally {
      if (!_closed) {
        saving = false;
        notifyListeners();
      }
    }
  }

  String _message(Object error) => switch (error) {
    AppException(:final message) => message,
    FirebaseException(code: 'permission-denied') => 'Firebase denegó la operación. Comprueba tus permisos e inténtalo de nuevo.',
    _ => 'No se pudo completar la operación. Inténtalo de nuevo.',
  };

  @override
  void dispose() {
    _closed = true;
    _request++;
    super.dispose();
  }
}
