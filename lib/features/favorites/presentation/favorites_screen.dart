import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_message.dart';
import '../../../core/session/current_user.dart';
import '../../../core/theme/app_theme.dart';
import '../data/eventpass_database.dart';
import '../data/favorite_events_repository.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({required this.firebaseReady, this.repository, super.key});
  final bool firebaseReady;
  final FavoriteEventsRepository? repository;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final FavoriteEventsRepository _repository = widget.repository ?? FavoriteEventsRepository(EventPassDatabase.instance);
  late final String? _userId = currentUserId(firebaseReady: widget.firebaseReady);
  late Future<List<FavoriteEventRecord>> _favorites = _load();

  Future<List<FavoriteEventRecord>> _load() => _userId == null ? Future.value(const []) : _repository.listFor(_userId);

  Future<void> _remove(FavoriteEventRecord favorite) async {
    try {
      await _repository.remove(userId: favorite.userId, eventId: favorite.eventId);
      if (mounted) setState(() { _favorites = _load(); });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userMessage(error, fallback: 'No se pudo quitar el favorito.'))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mis favoritos')),
        body: _userId == null
            ? _Message(text: 'Inicia sesión para ver tus eventos favoritos.', action: FilledButton(onPressed: () => context.push('/ingresar'), child: const Text('Iniciar sesión')))
            : FutureBuilder<List<FavoriteEventRecord>>(
                future: _favorites,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (snapshot.hasError) {
                    return _Message(
                      text: 'No se pudieron leer tus favoritos.',
                      action: TextButton(onPressed: () => setState(() { _favorites = _load(); }), child: const Text('Intentar de nuevo')),
                    );
                  }
                  final favorites = snapshot.data ?? const [];
                  if (favorites.isEmpty) return const _Message(text: 'Aún no guardaste eventos. Toca el corazón en un evento para tenerlo aquí.');
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.border),
                    itemBuilder: (context, index) {
                      final favorite = favorites[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox.square(
                            dimension: 56,
                            child: Image.network(favorite.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.elevated, child: Icon(Icons.event))),
                          ),
                        ),
                        title: Text(favorite.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${favorite.startsAt.day}/${favorite.startsAt.month}/${favorite.startsAt.year} · ${favorite.venue}', maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: IconButton(tooltip: 'Quitar de favoritos', icon: const Icon(Icons.favorite, color: AppColors.accent), onPressed: () => _remove(favorite)),
                        onTap: () => context.push('/eventos/${favorite.eventId}'),
                      );
                    },
                  );
                },
              ),
      );
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ]),
        ),
      );
}
