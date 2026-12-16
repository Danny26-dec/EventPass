import 'package:flutter/foundation.dart';

import '../data/digital_tickets_repository.dart';

/// Copia una reserva de Firestore a la base local (ver `TicketSyncService`).
typedef SyncReservation = Future<void> Function({required String eventId, required String userId});

/// Estado de "Mis entradas": muestra la copia local (SQLite) y la actualiza
/// con Firestore, que es la fuente oficial del estado de cada reserva.
class MyTicketsViewModel extends ChangeNotifier {
  MyTicketsViewModel({required this.userId, required this._tickets, required this._syncReservation});

  /// `null` cuando hay Firebase pero nadie inició sesión.
  final String? userId;
  final DigitalTicketsRepository _tickets;
  final SyncReservation _syncReservation;

  List<DigitalTicket> tickets = const [];
  bool isLoading = false;
  bool loadFailed = false;

  /// `true` si alguna entrada no se pudo confirmar con Firestore y se muestra
  /// la copia guardada en el teléfono.
  bool offline = false;

  bool get needsLogin => userId == null;

  /// [showSpinner] es `false` al deslizar para actualizar, porque ese gesto ya
  /// muestra su propio indicador.
  Future<void> load({bool showSpinner = true}) async {
    final userId = this.userId;
    if (userId == null) return;
    isLoading = showSpinner;
    loadFailed = false;
    notifyListeners();
    try {
      final cached = await _tickets.historyFor(userId);
      var syncFailed = false;
      for (final ticket in cached) {
        try {
          await _syncReservation(eventId: ticket.eventId, userId: userId);
        } catch (_) {
          syncFailed = true;
        }
      }
      tickets = await _tickets.historyFor(userId);
      offline = syncFailed;
    } catch (_) {
      loadFailed = true;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
