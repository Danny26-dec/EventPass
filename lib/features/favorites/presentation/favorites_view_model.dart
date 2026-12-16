import 'package:flutter/foundation.dart';

import '../../../core/errors/error_message.dart';
import '../data/favorite_events_repository.dart';

/// Estado de la pantalla "Mis favoritos": lee y quita los eventos guardados
/// en SQLite para la cuenta activa. La vista solo dibuja lo que hay aquí.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel({required this.userId, required this._repository});

  /// `null` cuando hay Firebase pero nadie inició sesión.
  final String? userId;
  final FavoriteEventsRepository _repository;

  List<FavoriteEventRecord> favorites = const [];
  bool isLoading = false;
  bool loadFailed = false;

  bool get needsLogin => userId == null;

  Future<void> load() async {
    final userId = this.userId;
    if (userId == null) return;
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    try {
      favorites = await _repository.listFor(userId);
    } catch (_) {
      loadFailed = true;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Quita un favorito. Devuelve el mensaje de error, o `null` si salió bien.
  Future<String?> remove(FavoriteEventRecord favorite) async {
    try {
      await _repository.remove(userId: favorite.userId, eventId: favorite.eventId);
      favorites = favorites.where((item) => item.eventId != favorite.eventId).toList();
      notifyListeners();
      return null;
    } catch (error) {
      return userMessage(error, fallback: 'No se pudo quitar el favorito.');
    }
  }
}
