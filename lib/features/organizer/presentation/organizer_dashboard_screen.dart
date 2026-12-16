import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';
import '../../profile/data/firestore_profile_repository.dart';
import 'organizer_dashboard_view_model.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<OrganizerDashboardScreen> createState() =>
      _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  // Sin Firebase no se crea: el panel solo muestra cómo configurarlo.
  late final OrganizerDashboardViewModel? _viewModel = widget.firebaseReady
      ? OrganizerDashboardViewModel(
          userId: FirebaseAuth.instance.currentUser?.uid,
          events: FirestoreEventRepository(FirebaseFirestore.instance),
          roleOf: FirestoreProfileRepository(FirebaseFirestore.instance).roleOf,
          signOut: FirebaseAuth.instance.signOut,
        )
      : null;

  @override
  void initState() {
    super.initState();
    _viewModel?.load();
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  void _showError(String? message) {
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Al volver del formulario se recarga la lista para ver los cambios.
  Future<void> _openAndReload(String location) async {
    await context.push(location);
    await _viewModel?.load();
  }

  Future<void> _signOut() async {
    await _viewModel?.signOut();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const AppBackButton(fallbackLocation: '/perfil'),
      title: const Text('Mis eventos'),
      actions: [
        IconButton(
          tooltip: 'Mi cuenta',
          onPressed: _viewModel == null ? null : () => context.push('/perfil'),
          icon: const Icon(Icons.account_circle_outlined),
        ),
        IconButton(
          tooltip: 'Cerrar sesión',
          onPressed: _viewModel == null ? null : _signOut,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _viewModel == null
          ? null
          : () => _openAndReload('/organizador/eventos/nuevo'),
      icon: const Icon(Icons.add),
      label: const Text('Crear evento'),
    ),
    body: ResponsiveContent(maxWidth: 960, child: _body()),
  );

  Widget _body() {
    final viewModel = _viewModel;
    if (viewModel == null) {
      return const _SetupMessage(
        text: 'Conecta Firebase para gestionar tus eventos.',
      );
    }
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.needsLogin) {
          return Center(
            child: FilledButton(
              onPressed: () => context.push('/ingresar'),
              child: const Text('Inicia sesión'),
            ),
          );
        }
        if (viewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final error = viewModel.errorMessage;
        if (error != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SetupMessage(text: error),
                TextButton(
                  onPressed: viewModel.load,
                  child: const Text('Intentar de nuevo'),
                ),
              ],
            ),
          );
        }
        if (!viewModel.isOrganizer) {
          return const _SetupMessage(
            text: 'El panel de organización está disponible únicamente para cuentas con el rol Organizador.',
          );
        }
        final events = viewModel.events;
        if (events.isEmpty) {
          return const _SetupMessage(
            text: 'Todavía no tienes eventos. Crea uno para empezar.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final Event event = events[index];
            return _OrganizerEventTile(
              event: event,
              onEdit: () =>
                  _openAndReload('/organizador/eventos/${event.id}/editar'),
              onParticipants: () => context.push(
                '/organizador/eventos/${event.id}/participantes',
              ),
              onTogglePublish: () async =>
                  _showError(await viewModel.togglePublished(event)),
              onCancel: () async =>
                  _showError(await viewModel.cancelEvent(event)),
            );
          },
        );
      },
    );
  }
}

class _OrganizerEventTile extends StatelessWidget {
  const _OrganizerEventTile({
    required this.event,
    required this.onEdit,
    required this.onParticipants,
    required this.onTogglePublish,
    required this.onCancel,
  });
  final Event event;
  final VoidCallback onEdit;
  final VoidCallback onParticipants;
  final VoidCallback onTogglePublish;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.elevated,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${event.reservedCount}/${event.capacity}',
                style: const TextStyle(color: AppColors.accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            event.venue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: {'moderated', 'deleted'}.contains(event.status)
                    ? null
                    : onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),
              TextButton.icon(
                onPressed: onParticipants,
                icon: const Icon(Icons.groups_outlined),
                label: const Text('Participantes'),
              ),
              if (!{
                'cancelled',
                'moderated',
                'deleted',
              }.contains(event.status)) ...[
                TextButton(
                  onPressed: onTogglePublish,
                  child: Text(
                    event.status == 'published' ? 'Pausar' : 'Publicar',
                  ),
                ),
                TextButton(
                  onPressed: onCancel,
                  child: const Text('Cancelar evento'),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(switch (event.status) {
                    'moderated' => 'Retirado por administración',
                    'deleted' => 'Eliminado por administración',
                    _ => 'Cancelado',
                  }, style: TextStyle(color: AppColors.muted)),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _SetupMessage extends StatelessWidget {
  const _SetupMessage({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted),
      ),
    ),
  );
}
