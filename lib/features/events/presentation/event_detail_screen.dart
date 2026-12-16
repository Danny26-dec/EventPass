import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/current_user.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../favorites/data/eventpass_database.dart';
import '../../favorites/data/favorite_events_repository.dart';
import '../../profile/data/firestore_profile_repository.dart';
import '../../reservations/data/firestore_reservation_service.dart';
import '../../tickets/data/digital_tickets_repository.dart';
import '../../tickets/data/ticket_sync_service.dart';
import '../data/firestore_event_repository.dart';
import '../data/sample_events.dart';
import 'event_detail_view_model.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    required this.eventId,
    required this.firebaseReady,
    super.key,
  });
  final String eventId;
  final bool firebaseReady;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final _viewModel = _createViewModel();

  EventDetailViewModel _createViewModel() {
    final firestore = widget.firebaseReady ? FirebaseFirestore.instance : null;
    return EventDetailViewModel(
      eventId: widget.eventId,
      currentUserId: () => currentUserId(firebaseReady: widget.firebaseReady),
      loadEvent: firestore == null
          ? () async => sampleEvents
                .where((event) => event.id == widget.eventId)
                .firstOrNull
          : () => FirestoreEventRepository(firestore).fetchById(widget.eventId),
      favorites: FavoriteEventsRepository(EventPassDatabase.instance),
      reservations: firestore == null
          ? null
          : FirestoreReservationService(firestore),
      roleOf: firestore == null
          ? (_) async => null
          : FirestoreProfileRepository(firestore).roleOf,
      syncTicket: firestore == null
          ? null
          : TicketSyncService(
              firestore: firestore,
              tickets: DigitalTicketsRepository(EventPassDatabase.instance),
            ).syncReservation,
    );
  }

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

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggleFavorite() async {
    final message = await _viewModel.toggleFavorite();
    if (mounted) _showMessage(message);
  }

  Future<void> _reserveOrCancel() async {
    if (_viewModel.userId == null) {
      _showMessage('Inicia sesión para reservar tu entrada.');
      context.push('/ingresar');
      return;
    }
    final message = _viewModel.isReserved
        ? await _viewModel.cancelReservation()
        : await _viewModel.reserve();
    if (mounted) _showMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/eventos'),
        title: const Text('Detalle del evento'),
      ),
      body: ResponsiveContent(
        maxWidth: 760,
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            final event = _viewModel.event;
            if (_viewModel.loadFailed || event == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No pudimos cargar este evento. Intenta nuevamente más tarde.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(
                    aspectRatio: 1.25,
                    child: Image.network(
                      event.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: AppColors.elevated,
                        child: Icon(Icons.event, size: 56),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  event.category.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        event.title,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      tooltip: _viewModel.isFavorite
                          ? 'Quitar de favoritos'
                          : 'Guardar en favoritos',
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        _viewModel.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _DetailLine(
                  icon: Icons.calendar_month_outlined,
                  text:
                      '${event.startsAt.day}/${event.startsAt.month}/${event.startsAt.year} · ${event.startsAt.hour.toString().padLeft(2, '0')}:${event.startsAt.minute.toString().padLeft(2, '0')}',
                ),
                _DetailLine(
                  icon: Icons.location_on_outlined,
                  text: event.venue,
                ),
                _DetailLine(
                  icon: Icons.confirmation_number_outlined,
                  text:
                      '${event.remainingPlaces} cupos disponibles · Entrada gratuita',
                ),
                const SizedBox(height: 22),
                Text(
                  event.description,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.muted, height: 1.5),
                ),
                if (!widget.firebaseReady) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Evento de ejemplo · La reserva se habilitará al configurar Firebase.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    if (event.latitude != null && event.longitude != null)
                      OutlinedButton.icon(
                        onPressed: () => context.push('/mapa'),
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Ver en el mapa'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text:
                                '${event.title} · ${event.venue} · ${event.startsAt.day}/${event.startsAt.month}/${event.startsAt.year}',
                          ),
                        );
                        if (mounted) {
                          _showMessage('Información del evento copiada.');
                        }
                      },
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Compartir'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: !_viewModel.canReserve || _viewModel.isBusy
                        ? null
                        : _reserveOrCancel,
                    child: _viewModel.isBusy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _viewModel.isReserved
                                ? 'Cancelar mi reserva'
                                : 'Reservar entrada',
                          ),
                  ),
                ),
                if (_viewModel.isReserved)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.push('/mis-entradas'),
                      icon: const Icon(Icons.qr_code),
                      label: const Text('Ver mi entrada digital'),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Row(
      children: [
        Icon(icon, size: 19, color: AppColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: AppColors.muted)),
        ),
      ],
    ),
  );
}
