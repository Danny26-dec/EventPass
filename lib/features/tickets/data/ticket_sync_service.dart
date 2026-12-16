import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import 'digital_tickets_repository.dart';

/// Copia una reserva de Firestore a la base local. Es la firma de
/// [TicketSyncService.syncReservation]; los ViewModels la reciben así para
/// poder probarlos sin Firebase.
typedef SyncReservation = Future<void> Function({required String eventId, required String userId});

/// Copies a reservation that already exists in Firestore into the local
/// ticket/history cache. Firestore remains the authority for entry validation.
class TicketSyncService {
  TicketSyncService({required this._firestore, required this._tickets});

  final FirebaseFirestore _firestore;
  final DigitalTicketsRepository _tickets;

  Future<void> syncReservation({required String eventId, required String userId}) async {
    try {
      final eventRef = _firestore.collection('events').doc(eventId);
      final reservationRef = eventRef.collection('reservations').doc(userId);
      final eventSnapshot = await eventRef.get();
      final reservationSnapshot = await reservationRef.get();
      final event = eventSnapshot.data();
      final reservation = reservationSnapshot.data();
      if (event == null || reservation == null || reservation['userId'] != userId || reservation['eventId'] != eventId) {
        throw const AppException('No se pudo confirmar la reserva en EventPass.');
      }
      final startsAt = DateTime.tryParse(event['startsAt'] as String? ?? '');
      if (startsAt == null) throw const AppException('El evento no tiene una fecha válida.');
      final reservedAt = (reservation['reservedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      final ticket = DigitalTicket(
        ticketId: '$eventId-$userId',
        eventId: eventId,
        userId: userId,
        eventTitle: event['title'] as String? ?? 'Evento EventPass',
        venue: event['venue'] as String? ?? '',
        startsAt: startsAt,
        reservedAt: reservedAt,
        status: reservation['status'] as String? ?? 'reserved',
      );
      if (ticket.status != 'reserved' && ticket.status != 'cancelled') throw const AppException('El estado de la reserva no es válido.');
      await _tickets.cacheReservation(ticket);
    } on FirebaseException catch (error) {
      throw AppException('No se pudo sincronizar la entrada digital.', cause: error);
    }
  }
}
