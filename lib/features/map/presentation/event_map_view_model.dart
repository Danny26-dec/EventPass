import 'package:flutter/foundation.dart';

import '../../events/domain/event.dart';

/// Estado del mapa de eventos: carga los eventos publicados, se queda con los
/// que tienen coordenadas y recuerda cuál marcador está seleccionado.
class EventMapViewModel extends ChangeNotifier {
  EventMapViewModel({required this._loadEvents});

  final Future<List<Event>> Function() _loadEvents;

  List<Event> mappedEvents = const [];
  Event? selected;
  bool isLoading = false;
  bool loadFailed = false;

  Future<void> load() async {
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    try {
      final events = await _loadEvents();
      mappedEvents = events.where((event) => event.latitude != null && event.longitude != null).toList();
    } catch (_) {
      loadFailed = true;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Selecciona un marcador, o cierra la tarjeta con `null`.
  void select(Event? event) {
    selected = event;
    notifyListeners();
  }
}
