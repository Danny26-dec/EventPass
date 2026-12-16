import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/session/current_user.dart';
import '../../../core/theme/app_theme.dart';
import '../../favorites/data/eventpass_database.dart';
import '../data/digital_tickets_repository.dart';
import '../data/ticket_sync_service.dart';
import 'digital_ticket_card.dart';
import 'my_tickets_view_model.dart';

/// Entradas digitales e historial de inscripciones de la cuenta activa.
/// La lógica de carga y sincronización está en [MyTicketsViewModel].
class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  String _filter = 'active';
  // Sin Firebase no se crea: cada entrada depende de una reserva real.
  late final MyTicketsViewModel? _viewModel = widget.firebaseReady ? _createViewModel() : null;

  MyTicketsViewModel _createViewModel() {
    final tickets = DigitalTicketsRepository(EventPassDatabase.instance);
    return MyTicketsViewModel(
      userId: currentUserId(firebaseReady: true),
      tickets: tickets,
      syncReservation: TicketSyncService(firestore: FirebaseFirestore.instance, tickets: tickets).syncReservation,
    );
  }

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

  @override
  Widget build(BuildContext context) {
    final viewModel = _viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Mis entradas')),
      body: viewModel == null
          ? const _Notice('Las entradas digitales se habilitan al conectar Firebase, porque cada entrada depende de una reserva real.')
          : ListenableBuilder(listenable: viewModel, builder: (context, _) => _body(viewModel)),
    );
  }

  Widget _body(MyTicketsViewModel viewModel) {
    if (viewModel.needsLogin) {
      return _Notice('Inicia sesión para ver tus entradas.', action: FilledButton(onPressed: () => context.push('/ingresar'), child: const Text('Iniciar sesión')));
    }
    if (viewModel.isLoading) return const Center(child: CircularProgressIndicator());
    if (viewModel.loadFailed) {
      return _Notice('No se pudo leer tu historial.', action: TextButton(onPressed: viewModel.load, child: const Text('Intentar de nuevo')));
    }
    if (viewModel.tickets.isEmpty) return const _Notice('Todavía no tienes reservas. Cuando reserves un evento, tu entrada aparecerá aquí.');
    final filtered = viewModel.tickets.where((ticket) {
      if (_filter == 'cancelled') return ticket.status == 'cancelled';
      return ticket.status != 'cancelled';
    }).toList();
    return RefreshIndicator(
      onRefresh: () => viewModel.load(showSpinner: false),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        Row(children: [
          FilterChip(
            selected: _filter == 'active',
            label: const Text('Activas'),
            onSelected: (_) => setState(() => _filter = 'active'),
          ),
          const SizedBox(width: 8),
          FilterChip(
            selected: _filter == 'cancelled',
            label: const Text('Canceladas'),
            onSelected: (_) => setState(() => _filter = 'cancelled'),
          ),
        ]),
        const SizedBox(height: 12),
        if (viewModel.offline)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Sin conexión: se muestran los datos guardados en el teléfono.', style: TextStyle(color: AppColors.muted, fontSize: 14.5)),
          ),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: Text('No hay entradas en esta categoría.', style: TextStyle(color: AppColors.muted))),
          )
        else
          for (final ticket in filtered) Padding(padding: const EdgeInsets.only(bottom: 14), child: DigitalTicketCard(ticket: ticket)),
      ]),
    );
  }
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
