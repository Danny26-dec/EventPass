import 'package:flutter/foundation.dart';

import 'database_factory.dart';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base SQLite local de EventPass: favoritos y copia local de las entradas.
/// Las dos tablas guardan el `user_id` para separar los datos de cada cuenta.
class EventPassDatabase {
  EventPassDatabase({DatabaseFactory? factory, String? path})
    // ignore: prefer_initializing_formals
    : _factory = factory,
      _path = path; // ignore: prefer_initializing_formals

  static final EventPassDatabase instance = EventPassDatabase();

  final DatabaseFactory? _factory;
  final String? _path;
  Database? _database;

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;
    final factory = _factory ?? eventPassDatabaseFactory();
    final path =
        _path ??
        (kIsWeb
            ? 'eventpass.db'
            : p.join(await factory.getDatabasesPath(), 'eventpass.db'));
    return _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => _createTables(db),
      ),
    );
  }

  static Future<void> _createTables(Database db) async {
    await db.execute('''CREATE TABLE favorite_events (
      user_id TEXT NOT NULL, event_id TEXT NOT NULL, title TEXT NOT NULL,
      image_url TEXT NOT NULL, venue TEXT NOT NULL, starts_at TEXT NOT NULL,
      saved_at TEXT NOT NULL, PRIMARY KEY (user_id, event_id)
    )''');
    await db.execute('''CREATE TABLE digital_tickets (
      ticket_id TEXT PRIMARY KEY, event_id TEXT NOT NULL, user_id TEXT NOT NULL,
      event_title TEXT NOT NULL, venue TEXT NOT NULL, starts_at TEXT NOT NULL,
      reserved_at TEXT NOT NULL, status TEXT NOT NULL, UNIQUE(event_id, user_id)
    )''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
