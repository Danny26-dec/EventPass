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
  String searchQuery = '';
  String statusFilter = 'all';

  bool get needsLogin => userId == null;
  bool get isOrganizer => role == 'organizer';

  int get totalCount => events.length;
  int get publishedCount =>
      events.where((event) => event.status == 'published').length;
  int get draftCount => events.where((event) => event.status == 'draft').length;
  int get totalReserved =>
      events.fold<int>(0, (sum, event) => sum + event.reservedCount);

  List<Event> get visibleEvents {
    final query = searchQuery.trim().toLowerCase();
    return events.where((event) {
      if (statusFilter != 'all' && event.status != statusFilter) return false;
      if (query.isEmpty) return true;
      return event.title.toLowerCase().contains(query) ||
          event.venue.toLowerCase().contains(query);
    }).toList();
  }

  void setSearchQuery(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void setStatusFilter(String value) {
    statusFilter = value;
    notifyListeners();
  }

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

  Future<String?> deleteDraft(Event event) {
    if (event.status != 'draft' || event.reservedCount > 0) {
      return Future.value('Solo puedes eliminar borradores sin reservas.');
    }
    return _run(() => _events.deleteDraftOrEmptyEvent(event.id));
  }

  Future<String?> duplicateEvent(Event event, String Function() newEventId) {
    final organizerId = userId;
    if (organizerId == null) {
      return Future.value('Inicia sesión para duplicar eventos.');
    }
    final nextStartsAt = event.startsAt.isAfter(DateTime.now())
        ? event.startsAt
        : DateTime.now().add(const Duration(days: 7));
    final copy = Event(
      id: newEventId(),
      title: '${event.title} (Copia)',
      category: event.category,
      description: event.description,
      imageUrl: event.imageUrl,
      venue: event.venue,
      startsAt: nextStartsAt,
      capacity: event.capacity,
      reservedCount: 0,
      status: 'draft',
      latitude: event.latitude,
      longitude: event.longitude,
    );
    return _run(() => _events.create(event: copy, organizerId: organizerId));
  }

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
