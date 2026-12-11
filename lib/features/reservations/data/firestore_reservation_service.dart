import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';

/// Atomically keeps a user's reservation unique and the event's seat count in sync.
class FirestoreReservationService {
  FirestoreReservationService(this._firestore);

  final FirebaseFirestore _firestore;

  Future<void> reserve({required String eventId, required String userId}) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    final reservationRef = eventRef.collection('reservations').doc(userId);
    await _firestore.runTransaction((transaction) async {
      final eventSnapshot = await transaction.get(eventRef);
      final reservationSnapshot = await transaction.get(reservationRef);
      if (!eventSnapshot.exists) throw const AppException('Este evento ya no está disponible.');
      final event = eventSnapshot.data()!;
      if (event['status'] != 'published') throw const AppException('Este evento no está aceptando reservas.');
      if (reservationSnapshot.exists && reservationSnapshot.data()?['status'] == 'reserved') {
        throw const AppException('Ya tienes una reserva para este evento.');
      }
      final capacity = (event['capacity'] as num?)?.toInt() ?? 0;
      final reserved = (event['reservedCount'] as num?)?.toInt() ?? 0;
      if (capacity <= reserved) throw const AppException('Ya no quedan cupos disponibles.');

      transaction.update(eventRef, {'reservedCount': reserved + 1});
      transaction.set(reservationRef, {
        'userId': userId,
        'eventId': eventId,
        'status': 'reserved',
        'reservedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancel({required String eventId, required String userId}) async {
    final eventRef = _firestore.collection('events').doc(eventId);
    final reservationRef = eventRef.collection('reservations').doc(userId);
    await _firestore.runTransaction((transaction) async {
      final eventSnapshot = await transaction.get(eventRef);
      final reservationSnapshot = await transaction.get(reservationRef);
      if (!reservationSnapshot.exists || reservationSnapshot.data()?['status'] != 'reserved') {
        throw const AppException('No tienes una reserva activa para este evento.');
      }
      if (!eventSnapshot.exists) throw const AppException('No se encontró el evento asociado a la reserva.');

      final event = eventSnapshot.data()!;
      final reserved = (event['reservedCount'] as num?)?.toInt() ?? 0;
      transaction.update(eventRef, {'reservedCount': reserved > 0 ? reserved - 1 : 0});
      transaction.update(reservationRef, {'status': 'cancelled', 'cancelledAt': FieldValue.serverTimestamp()});
    });
  }

  Future<String?> statusFor({required String eventId, required String userId}) async {
    final snapshot = await _firestore.collection('events').doc(eventId).collection('reservations').doc(userId).get();
    return snapshot.data()?['status'] as String?;
  }
}
