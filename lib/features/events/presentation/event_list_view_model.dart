import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../domain/event.dart';
import 'event_category_chips.dart';

/// Estado del catálogo de eventos que comparten Inicio y Eventos: carga los
/// eventos publicados y los filtra por categoría y por texto.
class EventListViewModel extends ChangeNotifier {
  EventListViewModel({required this._loadEvents});

  final Future<List<Event>> Function() _loadEvents;

  List<Event> events = const [];
  bool isLoading = false;
  String? errorMessage;
  String category = 'Todo';
  String query = '';

  /// Eventos que coinciden con la categoría elegida y con lo que se buscó.
  List<Event> get visibleEvents {
    final text = query.toLowerCase();
    return events.where((event) {
      final matchesCategory = EventCategoryChips.matches(
        category,
        event.category,
      );
      final matchesSearch =
          event.title.toLowerCase().contains(text) ||
          event.venue.toLowerCase().contains(text);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      events = await _loadEvents();
    } catch (error) {
      errorMessage = userMessage(
        error,
        fallback: 'No se pudieron cargar los eventos.',
      );
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void selectCategory(String value) {
    category = value;
    notifyListeners();
  }

  void search(String text) {
    query = text.trim();
    notifyListeners();
  }
}
