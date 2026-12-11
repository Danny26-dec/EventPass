import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/firestore_event_repository.dart';
import '../data/sample_events.dart';
import '../domain/event.dart';
import '../../reservations/data/firestore_reservation_service.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({required this.eventId, required this.firebaseReady, super.key});
  final String eventId;
  final bool firebaseReady;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool _isReserving = false;
  bool _isReserved = false;

  @override
  void initState() {
    super.initState();
    _refreshReservation();
  }

  Future<void> _refreshReservation() async {
    if (!widget.firebaseReady) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final status = await FirestoreReservationService(FirebaseFirestore.instance).statusFor(eventId: widget.eventId, userId: user.uid);
      if (mounted) setState(() => _isReserved = status == 'reserved');
    } catch (_) {
      // The event details remain readable if reservation status is unavailable.
    }
  }

  Future<void> _reserve() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inicia sesión para reservar tu entrada.')));
      context.push('/ingresar');
      return;
    }
    setState(() => _isReserving = true);
    try {
      await FirestoreReservationService(FirebaseFirestore.instance).reserve(eventId: widget.eventId, userId: user.uid);
      if (mounted) {
        setState(() => _isReserved = true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Tu entrada gratuita quedó reservada!')));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isReserving = false);
    }
  }

  Future<void> _cancelReservation() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isReserving = true);
    try {
      await FirestoreReservationService(FirebaseFirestore.instance).cancel(eventId: widget.eventId, userId: user.uid);
      if (mounted) {
        setState(() => _isReserved = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Se canceló tu reserva.')));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isReserving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventFuture = widget.firebaseReady
        ? FirestoreEventRepository(FirebaseFirestore.instance).fetchById(widget.eventId)
        : Future.value(sampleEvents.where((event) => event.id == widget.eventId).firstOrNull);
    return Scaffold(
      appBar: AppBar(leading: IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)), title: const Text('Detalle del evento')),
      body: FutureBuilder<Event?>(
        future: eventFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final event = snapshot.data;
          if (snapshot.hasError || event == null) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No pudimos cargar este evento. Intenta nuevamente más tarde.', textAlign: TextAlign.center)));
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: AspectRatio(aspectRatio: 1.25, child: Image.network(event.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.elevated, child: Icon(Icons.event, size: 56)))),
              ),
              const SizedBox(height: 22),
              Text(event.category.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              Text(event.title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              _DetailLine(icon: Icons.calendar_month_outlined, text: '${event.startsAt.day}/${event.startsAt.month}/${event.startsAt.year} · ${event.startsAt.hour.toString().padLeft(2, '0')}:${event.startsAt.minute.toString().padLeft(2, '0')}'),
              _DetailLine(icon: Icons.location_on_outlined, text: event.venue),
              _DetailLine(icon: Icons.confirmation_number_outlined, text: '${event.remainingPlaces} cupos disponibles · Entrada gratuita'),
              const SizedBox(height: 22),
              Text(event.description, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.muted, height: 1.5)),
              if (!widget.firebaseReady) ...[
                const SizedBox(height: 18),
                const Text('Evento de ejemplo · La reserva se habilitará al configurar Firebase.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: !widget.firebaseReady || _isReserving ? null : _isReserved ? _cancelReservation : _reserve,
                  child: _isReserving ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_isReserved ? 'Cancelar mi reserva' : 'Reservar entrada'),
                ),
              ),
            ],
          );
        },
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
        child: Row(children: [Icon(icon, size: 19, color: AppColors.accent), const SizedBox(width: 10), Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted))) ]),
      );
}
