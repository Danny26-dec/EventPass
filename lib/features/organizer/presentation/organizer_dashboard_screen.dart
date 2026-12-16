import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<OrganizerDashboardScreen> createState() =>
      _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  late Future<List<Event>> _events;
  late Future<String?> _role;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final user = widget.firebaseReady
        ? FirebaseAuth.instance.currentUser
        : null;
    _events = user == null
        ? Future.value([])
        : FirestoreEventRepository(FirebaseFirestore.instance)
              .fetchOwned(user.uid);
    _role = user == null
        ? Future.value(null)
        : FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get()
              .then((snapshot) => snapshot.data()?['role'] as String?);
  }

  Future<void> _refreshAfter(Future<Object?> navigation) async {
    await navigation;
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const AppBackButton(fallbackLocation: '/perfil'),
      title: const Text('Mis eventos'),
      actions: [
        IconButton(
          tooltip: 'Cerrar sesión',
          onPressed: widget.firebaseReady
              ? () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) context.go('/');
                }
              : null,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: widget.firebaseReady
          ? () => _refreshAfter(context.push('/organizador/eventos/nuevo'))
          : null,
      icon: const Icon(Icons.add),
      label: const Text('Crear evento'),
    ),
    body: ResponsiveContent(
      maxWidth: 960,
      child: FutureBuilder<String?>(
        future: _role,
        builder: (context, roleSnapshot) {
          if (!widget.firebaseReady) {
            return const _SetupMessage(
              text: 'Conecta Firebase para gestionar tus eventos.',
            );
          }
          if (FirebaseAuth.instance.currentUser == null) {
            return Center(
              child: FilledButton(
                onPressed: () => context.push('/ingresar'),
                child: const Text('Inicia sesión'),
              ),
            );
          }
          if (roleSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (roleSnapshot.hasError) {
            return _SetupMessage(
              text: 'No se pudo verificar tu rol: ${roleSnapshot.error}',
            );
          }
          if (roleSnapshot.data != 'organizer') {
            return const _SetupMessage(
              text: 'El panel de organización está disponible únicamente para cuentas con el rol Organizador.',
            );
          }
          return FutureBuilder<List<Event>>(
            future: _events,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text(snapshot.error.toString()));
              }
              final events = snapshot.data ?? [];
              if (events.isEmpty) {
                return const _SetupMessage(
                  text: 'Todavía no tienes eventos. Crea uno para empezar.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                itemCount: events.length,
                itemBuilder: (context, index) => _OrganizerEventTile(
                  event: events[index],
                  onEdit: () => _refreshAfter(
                    context.push(
                      '/organizador/eventos/${events[index].id}/editar',
                    ),
                  ),
                  onParticipants: () => context.push(
                    '/organizador/eventos/${events[index].id}/participantes',
                  ),
                  onTogglePublish: () => _runAction(
                    () => FirestoreEventRepository(FirebaseFirestore.instance)
                        .setPublished(
                          eventId: events[index].id,
                          published: events[index].status != 'published',
                        ),
                  ),
                  onCancel: () => _runAction(
                    () =>
                        FirestoreEventRepository(FirebaseFirestore.instance)
                            .cancelEvent(events[index].id),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(_reload);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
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
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),
              TextButton.icon(
                onPressed: onParticipants,
                icon: const Icon(Icons.groups_outlined),
                label: const Text('Participantes'),
              ),
              if (event.status != 'cancelled') ...[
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
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Cancelado',
                    style: TextStyle(color: AppColors.muted),
                  ),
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
