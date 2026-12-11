import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_message.dart';
import '../../../core/theme/app_theme.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';
import '../../media/data/cloudinary_uploader.dart';
import '../data/demo_events_seeder.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<OrganizerDashboardScreen> createState() => _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  late Future<List<Event>> _events;
  late Future<String?> _role;
  String? _seedProgress;

  /// Llena Firestore con los eventos de demostración de este organizador.
  Future<void> _loadDemoEvents() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _seedProgress != null) return;
    setState(() => _seedProgress = 'Preparando eventos...');
    final uploader = CloudinaryUploader();
    try {
      final created = await DemoEventsSeeder(events: FirestoreEventRepository(FirebaseFirestore.instance), uploader: uploader).seed(
        organizerId: user.uid,
        onProgress: (done, total) {
          if (mounted) setState(() => _seedProgress = 'Publicando eventos: $done de $total');
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(created == 0 ? 'Los eventos de demostración ya estaban cargados.' : 'Se publicaron $created eventos de demostración.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userMessage(error, fallback: 'No se pudieron cargar los eventos de demostración.'))));
    } finally {
      uploader.close();
      if (mounted) {
        setState(() {
          _seedProgress = null;
          _reload();
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final user = widget.firebaseReady ? FirebaseAuth.instance.currentUser : null;
    _events = user == null ? Future.value([]) : FirestoreEventRepository(FirebaseFirestore.instance).fetchOwned(user.uid);
    _role = user == null
        ? Future.value(null)
        : FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((snapshot) => snapshot.data()?['role'] as String?);
  }

  Future<void> _refreshAfter(Future<Object?> navigation) async {
    await navigation;
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Mis eventos'),
          bottom: _seedProgress == null
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(40),
                  child: Column(children: [
                    Text(_seedProgress!, style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ]),
                ),
          actions: [
            IconButton(
              tooltip: 'Cargar eventos de demostración',
              onPressed: widget.firebaseReady && _seedProgress == null ? _loadDemoEvents : null,
              icon: const Icon(Icons.auto_awesome),
            ),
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
          onPressed: widget.firebaseReady ? () => _refreshAfter(context.push('/organizador/eventos/nuevo')) : null,
          icon: const Icon(Icons.add),
          label: const Text('Crear evento'),
        ),
        body: FutureBuilder<String?>(
          future: _role,
          builder: (context, roleSnapshot) {
            if (!widget.firebaseReady) return const _SetupMessage(text: 'Conecta Firebase para gestionar tus eventos.');
            if (FirebaseAuth.instance.currentUser == null) {
              return Center(child: FilledButton(onPressed: () => context.push('/ingresar'), child: const Text('Inicia sesión')));
            }
            if (roleSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (roleSnapshot.data != 'organizer') {
              return const _SetupMessage(text: 'Tu cuenta es de participante. Una persona administradora debe habilitar el rol organizer desde Firebase para publicar eventos.');
            }
            return FutureBuilder<List<Event>>(
              future: _events,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text(snapshot.error.toString()));
                final events = snapshot.data ?? [];
                if (events.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('Todavía no tienes eventos. Crea uno o carga los de demostración para ver la app completa.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 16),
                        FilledButton.icon(onPressed: _seedProgress == null ? _loadDemoEvents : null, icon: const Icon(Icons.auto_awesome), label: const Text('Cargar eventos de demostración')),
                      ]),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
                  itemCount: events.length,
                  itemBuilder: (context, index) => _OrganizerEventTile(
                    event: events[index],
                    onEdit: () => _refreshAfter(context.push('/organizador/eventos/${events[index].id}/editar')),
                    onParticipants: () => context.push('/organizador/eventos/${events[index].id}/participantes'),
                    onTogglePublish: () => _runAction(() => FirestoreEventRepository(FirebaseFirestore.instance).setPublished(eventId: events[index].id, published: events[index].status != 'published')),
                    onCancel: () => _runAction(() => FirestoreEventRepository(FirebaseFirestore.instance).cancelEvent(events[index].id)),
                  ),
                );
              },
            );
          },
        ),
      );

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(_reload);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userMessage(error))));
    }
  }
}

class _OrganizerEventTile extends StatelessWidget {
  const _OrganizerEventTile({required this.event, required this.onEdit, required this.onParticipants, required this.onTogglePublish, required this.onCancel});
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(event.title, style: const TextStyle(fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              Text('${event.reservedCount}/${event.capacity}', style: const TextStyle(color: AppColors.accent)),
            ]),
            const SizedBox(height: 8),
            Text(event.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            Wrap(spacing: 4, children: [
              TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), label: const Text('Editar')),
              TextButton.icon(onPressed: onParticipants, icon: const Icon(Icons.groups_outlined), label: const Text('Participantes')),
              if (event.status != 'cancelled') ...[
                TextButton(onPressed: onTogglePublish, child: Text(event.status == 'published' ? 'Pausar' : 'Publicar')),
                TextButton(onPressed: onCancel, child: const Text('Cancelar evento')),
              ] else
                const Padding(padding: EdgeInsets.all(12), child: Text('Cancelado', style: TextStyle(color: AppColors.muted))),
            ]),
          ]),
        ),
      );
}

class _SetupMessage extends StatelessWidget {
  const _SetupMessage({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted))));
}
