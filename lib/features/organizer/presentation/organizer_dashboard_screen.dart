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

  Future<bool> _confirmDelete(String title) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar borrador'),
        content: Text('¿Eliminar "$title"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return result ?? false;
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
        final visible = viewModel.visibleEvents;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
          children: [
            _SummaryRow(viewModel: viewModel),
            const SizedBox(height: 12),
            TextField(
              onChanged: viewModel.setSearchQuery,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por título o lugar',
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    ('all', 'Todos'),
                    ('published', 'Publicados'),
                    ('draft', 'Borradores'),
                    ('cancelled', 'Cancelados'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: viewModel.statusFilter == item.$1,
                        label: Text(item.$2),
                        onSelected: (_) => viewModel.setStatusFilter(item.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'Ningún evento coincide con el filtro.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else
              for (final event in visible)
                _OrganizerEventTile(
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
                  onDuplicate: () async {
                    final error = await viewModel.duplicateEvent(
                      event,
                      () => FirebaseFirestore.instance
                          .collection('events')
                          .doc()
                          .id,
                    );
                    _showError(error ?? 'Borrador duplicado.');
                  },
                  onDeleteDraft:
                      event.status == 'draft' && event.reservedCount == 0
                      ? () async {
                          final ok = await _confirmDelete(event.title);
                          if (ok) {
                            _showError(await viewModel.deleteDraft(event));
                          }
                        }
                      : null,
                ),
          ],
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.viewModel});
  final OrganizerDashboardViewModel viewModel;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      _MetricChip(label: 'Total', value: '${viewModel.totalCount}'),
      _MetricChip(label: 'Publicados', value: '${viewModel.publishedCount}'),
      _MetricChip(label: 'Borradores', value: '${viewModel.draftCount}'),
      _MetricChip(label: 'Inscritos', value: '${viewModel.totalReserved}'),
    ],
  );
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.elevated,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.accent,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _OrganizerEventTile extends StatelessWidget {
  const _OrganizerEventTile({
    required this.event,
    required this.onEdit,
    required this.onParticipants,
    required this.onTogglePublish,
    required this.onCancel,
    required this.onDuplicate,
    this.onDeleteDraft,
  });
  final Event event;
  final VoidCallback onEdit;
  final VoidCallback onParticipants;
  final VoidCallback onTogglePublish;
  final VoidCallback onCancel;
  final VoidCallback onDuplicate;
  final VoidCallback? onDeleteDraft;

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
              TextButton.icon(
                onPressed: onDuplicate,
                icon: const Icon(Icons.copy_outlined, size: 18),
                label: const Text('Duplicar'),
              ),
              if (onDeleteDraft != null)
                TextButton.icon(
                  onPressed: onDeleteDraft,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Eliminar'),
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
