import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';

/// Una persona con reserva activa en el evento.
class Participant {
  const Participant({required this.userId, this.reservedAt});

  /// Convierte una reserva de Firestore (`events/{id}/reservations`) en un
  /// participante.
  factory Participant.fromReservation(Map<String, dynamic> reservation) {
    final reservedAt = reservation['reservedAt'];
    return Participant(
      userId: reservation['userId'] as String? ?? '',
      reservedAt: reservedAt is Timestamp ? reservedAt.toDate() : null,
    );
  }

  final String userId;
  final DateTime? reservedAt;
}

/// Estado de "Personas inscritas" de un evento del organizador.
class ParticipantsViewModel extends ChangeNotifier {
  ParticipantsViewModel({required this._loadReservations});

  /// Devuelve las reservas activas del evento tal como están en Firestore.
  final Future<List<Map<String, dynamic>>> Function() _loadReservations;

  List<Participant> participants = const [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final reservations = await _loadReservations();
      participants = reservations.map(Participant.fromReservation).toList();
    } catch (error) {
      errorMessage = userMessage(
        error,
        fallback: 'No se pudieron cargar las inscripciones.',
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
