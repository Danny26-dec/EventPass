import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/current_user.dart';
import '../../../core/theme/app_theme.dart';
import '../data/eventpass_database.dart';
import '../data/favorite_events_repository.dart';
import 'favorites_view_model.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({required this.firebaseReady, this.repository, super.key});
  final bool firebaseReady;
  final FavoriteEventsRepository? repository;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final _viewModel = FavoritesViewModel(
    userId: currentUserId(firebaseReady: widget.firebaseReady),
    repository: widget.repository ?? FavoriteEventsRepository(EventPassDatabase.instance),
  );

  @override
  void initState() {
    super.initState();
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _remove(FavoriteEventRecord favorite) async {
    final error = await _viewModel.remove(favorite);
    if (error != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mis favoritos')),
        body: ListenableBuilder(listenable: _viewModel, builder: (context, _) => _body()),
      );

  Widget _body() {
    if (_viewModel.needsLogin) {
      return _Message(text: 'Inicia sesión para ver tus eventos favoritos.', action: FilledButton(onPressed: () => context.push('/ingresar'), child: const Text('Iniciar sesión')));
    }
    if (_viewModel.isLoading) return const Center(child: CircularProgressIndicator());
    if (_viewModel.loadFailed) {
      return _Message(text: 'No se pudieron leer tus favoritos.', action: TextButton(onPressed: _viewModel.load, child: const Text('Intentar de nuevo')));
    }
    final favorites = _viewModel.favorites;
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
  }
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
