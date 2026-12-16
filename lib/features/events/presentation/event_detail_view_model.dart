import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../../favorites/data/favorite_events_repository.dart';
import '../../reservations/data/firestore_reservation_service.dart';
import '../../tickets/data/ticket_sync_service.dart';
import '../domain/event.dart';

/// Estado del detalle de un evento: el evento, su favorito local y la reserva
/// en Firestore con su entrada digital.
class EventDetailViewModel extends ChangeNotifier {
  EventDetailViewModel({
    required this.eventId,
    required this._currentUserId,
    required this._loadEvent,
    required this._favorites,
    required this._reservations,
    required this._roleOf,
    required this._syncTicket,
  });

  final String eventId;

  /// Se consulta cada vez, porque la persona puede iniciar sesión y volver.
  final String? Function() _currentUserId;
  final Future<Event?> Function() _loadEvent;
  final FavoriteEventsRepository _favorites;

  /// `null` cuando la app corre sin Firebase: entonces no se puede reservar.
  final FirestoreReservationService? _reservations;
  final Future<String?> Function(String userId) _roleOf;
  final SyncReservation? _syncTicket;

  Event? event;
  bool isLoading = false;
  bool loadFailed = false;
  bool isFavorite = false;
  bool isReserved = false;
  bool isBusy = false;

  /// Solo los participantes reservan. Sin sesión también se habilita, para
  /// que el botón lleve a iniciar sesión.
  bool canReserve = false;

  String? get userId => _currentUserId();

  Future<void> load() async {
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    try {
      event = await _loadEvent();
      loadFailed = event == null;
    } catch (_) {
      loadFailed = true;
    }
    await _loadFavorite();
    await _loadReservation();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _loadFavorite() async {
    final userId = this.userId;
    if (userId == null) return;
    try {
      isFavorite = await _favorites.contains(userId: userId, eventId: eventId);
    } catch (_) {
      // Si SQLite falla, el detalle sigue visible y el corazón queda vacío.
    }
  }

  Future<void> _loadReservation() async {
    final userId = this.userId;
    final reservations = _reservations;
    if (reservations == null) return;
    if (userId == null) {
      canReserve = true;
      return;
    }
    try {
      canReserve = await _roleOf(userId) == 'participant';
      if (!canReserve) return;
      isReserved =
          await reservations.statusFor(eventId: eventId, userId: userId) ==
          'reserved';
    } catch (_) {
      // El detalle sigue visible aunque no se pueda leer la reserva.
    }
  }

  /// Guarda o quita el evento de favoritos y devuelve el mensaje para el usuario.
  Future<String> toggleFavorite() async {
    final userId = this.userId;
    final event = this.event;
    if (userId == null) return 'Inicia sesión para guardar favoritos.';
    if (event == null) return 'No pudimos cargar este evento.';
    try {
      if (isFavorite) {
        await _favorites.remove(userId: userId, eventId: event.id);
      } else {
        await _favorites.save(
          FavoriteEventRecord.fromEvent(event, userId: userId),
        );
      }
      isFavorite = !isFavorite;
      notifyListeners();
      return isFavorite
          ? 'Guardado en tus favoritos.'
          : 'Quitado de tus favoritos.';
    } catch (error) {
      return userMessage(
        error,
        fallback: 'No se pudo actualizar tus favoritos.',
      );
    }
  }

  Future<String> reserve() => _changeReservation(reserve: true);

  Future<String> cancelReservation() => _changeReservation(reserve: false);

  Future<String> _changeReservation({required bool reserve}) async {
    final userId = this.userId;
    final reservations = _reservations;
    if (userId == null || reservations == null) {
      return 'Inicia sesión para reservar tu entrada.';
    }
    isBusy = true;
    notifyListeners();
    try {
      if (reserve) {
        await reservations.reserve(eventId: eventId, userId: userId);
      } else {
        await reservations.cancel(eventId: eventId, userId: userId);
      }
      isReserved = reserve;
      if (!await _syncLocalTicket(userId)) {
        return reserve
            ? 'Tu reserva está hecha, pero la entrada se actualizará cuando vuelvas a tener conexión.'
            : 'Se canceló tu reserva, pero tu historial se actualizará cuando vuelvas a tener conexión.';
      }
      return reserve
          ? '¡Tu entrada gratuita quedó reservada!'
          : 'Se canceló tu reserva.';
    } catch (error) {
      return userMessage(
        error,
        fallback: reserve
            ? 'No se pudo reservar. Revisa tu conexión e intenta de nuevo.'
            : 'No se pudo cancelar. Revisa tu conexión e intenta de nuevo.',
      );
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  /// Copia la reserva a la base local para la entrada digital y el historial.
  /// Si falla, la reserva en Firestore sigue siendo válida.
  Future<bool> _syncLocalTicket(String userId) async {
    final sync = _syncTicket;
    if (sync == null) return true;
    try {
      await sync(eventId: eventId, userId: userId);
      return true;
    } catch (_) {
      return false;
    }
  }
}
