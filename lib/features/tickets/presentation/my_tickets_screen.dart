import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/current_user.dart';
import '../../../core/theme/app_theme.dart';
import '../../favorites/data/eventpass_database.dart';
import '../data/digital_tickets_repository.dart';
import '../data/ticket_sync_service.dart';
import 'digital_ticket_card.dart';

/// Entradas digitales e historial de inscripciones de la cuenta activa.
/// Muestra la copia local (SQLite) y la actualiza con Firestore, que es la
/// fuente oficial del estado de cada reserva.
class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  final _tickets = DigitalTicketsRepository(EventPassDatabase.instance);
  late final String? _userId = widget.firebaseReady ? currentUserId(firebaseReady: true) : null;
  late Future<_TicketsResult> _result = _load();

  Future<_TicketsResult> _load() async {
    final userId = _userId;
    if (userId == null) return const _TicketsResult([], offline: false);
    final cached = await _tickets.historyFor(userId);
    final sync = TicketSyncService(firestore: FirebaseFirestore.instance, tickets: _tickets);
    var offline = false;
    for (final ticket in cached) {
      try {
        await sync.syncReservation(eventId: ticket.eventId, userId: userId);
      } catch (_) {
        offline = true;
      }
    }
    return _TicketsResult(await _tickets.historyFor(userId), offline: offline);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (!widget.firebaseReady) {
      body = const _Notice('Las entradas digitales se habilitan al conectar Firebase, porque cada entrada depende de una reserva real.');
    } else if (_userId == null) {
      body = _Notice('Inicia sesión para ver tus entradas.', action: FilledButton(onPressed: () => context.push('/ingresar'), child: const Text('Iniciar sesión')));
    } else {
      body = FutureBuilder<_TicketsResult>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return _Notice('No se pudo leer tu historial.', action: TextButton(onPressed: () => setState(() { _result = _load(); }), child: const Text('Intentar de nuevo')));
          }
          final result = snapshot.data!;
          if (result.tickets.isEmpty) return const _Notice('Todavía no tienes reservas. Cuando reserves un evento, tu entrada aparecerá aquí.');
          return RefreshIndicator(
            onRefresh: () async {
              setState(() { _result = _load(); });
              await _result;
            },
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
              if (result.offline)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Sin conexión: se muestran los datos guardados en el teléfono.', style: TextStyle(color: AppColors.muted, fontSize: 14.5)),
                ),
              for (final ticket in result.tickets) Padding(padding: const EdgeInsets.only(bottom: 14), child: DigitalTicketCard(ticket: ticket)),
            ]),
          );
        },
      );
    }
    return Scaffold(appBar: AppBar(title: const Text('Mis entradas')), body: body);
  }
}

class _TicketsResult {
  const _TicketsResult(this.tickets, {required this.offline});
  final List<DigitalTicket> tickets;
  final bool offline;
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.action});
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
