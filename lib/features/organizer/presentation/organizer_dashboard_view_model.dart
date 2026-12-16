import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';

/// Estado del panel "Mis eventos" del organizador.
class OrganizerDashboardViewModel extends ChangeNotifier {
  OrganizerDashboardViewModel({
    required this.userId,
    required this._events,
    required this._roleOf,
    required this._signOut,
  });

  /// `null` cuando nadie inició sesión.
  final String? userId;
  final FirestoreEventRepository _events;
  final Future<String?> Function(String userId) _roleOf;
  final Future<void> Function() _signOut;

  String? role;
  List<Event> events = const [];
  bool isLoading = false;
  String? errorMessage;

  bool get needsLogin => userId == null;
  bool get isOrganizer => role == 'organizer';

  Future<void> load() async {
    final userId = this.userId;
    if (userId == null) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      role = await _roleOf(userId);
      events = isOrganizer ? await _events.fetchOwned(userId) : const [];
    } catch (error) {
      errorMessage = userMessage(
        error,
        fallback: 'No se pudieron cargar tus eventos.',
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Publica o pausa el evento. Devuelve el mensaje de error, o `null` si
  /// salió bien.
  Future<String?> togglePublished(Event event) => _run(
    () => _events.setPublished(
      eventId: event.id,
      published: event.status != 'published',
    ),
  );

  Future<String?> cancelEvent(Event event) =>
      _run(() => _events.cancelEvent(event.id));

  Future<void> signOut() => _signOut();

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return null;
    } catch (error) {
      return userMessage(error);
    }
  }
}
