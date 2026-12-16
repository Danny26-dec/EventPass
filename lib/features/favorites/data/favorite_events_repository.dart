import 'package:sqflite/sqflite.dart';

import '../../events/domain/event.dart';
import 'eventpass_database.dart';

class FavoriteEventRecord {
  const FavoriteEventRecord({
    required this.userId,
    required this.eventId,
    required this.title,
    required this.imageUrl,
    required this.venue,
    required this.startsAt,
  });

  factory FavoriteEventRecord.fromEvent(
    Event event, {
    required String userId,
  }) => FavoriteEventRecord(
    userId: userId,
    eventId: event.id,
    title: event.title,
    imageUrl: event.imageUrl,
    venue: event.venue,
    startsAt: event.startsAt,
  );

  final String userId;
  final String eventId;
  final String title;
  final String imageUrl;
  final String venue;
  final DateTime startsAt;

  Map<String, Object?> toRow() => {
    'user_id': userId,
    'event_id': eventId,
    'title': title,
    'image_url': imageUrl,
    'venue': venue,
    'starts_at': startsAt.toIso8601String(),
    'saved_at': DateTime.now().toIso8601String(),
  };

  factory FavoriteEventRecord.fromRow(Map<String, Object?> row) =>
      FavoriteEventRecord(
        userId: row['user_id']! as String,
        eventId: row['event_id']! as String,
        title: row['title']! as String,
        imageUrl: row['image_url']! as String,
        venue: row['venue']! as String,
        startsAt: DateTime.parse(row['starts_at']! as String),
      );
}

/// Favoritos guardados en SQLite. Cada consulta filtra por usuario, así que
/// una cuenta nunca ve los favoritos de otra en el mismo teléfono.
class FavoriteEventsRepository {
  FavoriteEventsRepository(this._database);
  final EventPassDatabase _database;

  Future<void> save(FavoriteEventRecord event) async {
    final db = await _database.database;
    await db.insert(
      'favorite_events',
      event.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove({required String userId, required String eventId}) async {
    final db = await _database.database;
    await db.delete(
      'favorite_events',
      where: 'user_id = ? AND event_id = ?',
      whereArgs: [userId, eventId],
    );
  }

  Future<bool> contains({
    required String userId,
    required String eventId,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'favorite_events',
      columns: ['event_id'],
      where: 'user_id = ? AND event_id = ?',
      whereArgs: [userId, eventId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<FavoriteEventRecord>> listFor(String userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'favorite_events',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'saved_at DESC',
    );
    return rows.map(FavoriteEventRecord.fromRow).toList();
  }
}
