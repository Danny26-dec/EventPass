import 'package:sqflite/sqflite.dart';

import '../../favorites/data/eventpass_database.dart';

class DigitalTicket {
  const DigitalTicket({required this.ticketId, required this.eventId, required this.userId, required this.eventTitle, required this.venue, required this.startsAt, required this.reservedAt, required this.status});
  final String ticketId;
  final String eventId;
  final String userId;
  final String eventTitle;
  final String venue;
  final DateTime startsAt;
  final DateTime reservedAt;
  final String status;

  /// A display/QR payload only. Verify this ticket against Firestore at entry.
  String get qrPayload => 'eventpass://ticket/$ticketId';

  Map<String, Object?> toRow() => {
        'ticket_id': ticketId,
        'event_id': eventId,
        'user_id': userId,
        'event_title': eventTitle,
        'venue': venue,
        'starts_at': startsAt.toIso8601String(),
        'reserved_at': reservedAt.toIso8601String(),
        'status': status,
      };

  factory DigitalTicket.fromRow(Map<String, Object?> row) => DigitalTicket(
        ticketId: row['ticket_id']! as String,
        eventId: row['event_id']! as String,
        userId: row['user_id']! as String,
        eventTitle: row['event_title']! as String,
        venue: row['venue']! as String,
        startsAt: DateTime.parse(row['starts_at']! as String),
        reservedAt: DateTime.parse(row['reserved_at']! as String),
        status: row['status']! as String,
      );
}

class DigitalTicketsRepository {
  DigitalTicketsRepository(this._database);
  final EventPassDatabase _database;

  Future<void> cacheReservation(DigitalTicket ticket) async {
    final db = await _database.database;
    await db.insert('digital_tickets', ticket.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<DigitalTicket>> historyFor(String userId) async {
    final db = await _database.database;
    final rows = await db.query('digital_tickets', where: 'user_id = ?', whereArgs: [userId], orderBy: 'reserved_at DESC');
    return rows.map(DigitalTicket.fromRow).toList();
  }

  Future<void> updateStatus({required String eventId, required String userId, required String status}) async {
    if (status != 'reserved' && status != 'cancelled') throw ArgumentError.value(status, 'status');
    final db = await _database.database;
    await db.update('digital_tickets', {'status': status}, where: 'event_id = ? AND user_id = ?', whereArgs: [eventId, userId]);
  }
}
