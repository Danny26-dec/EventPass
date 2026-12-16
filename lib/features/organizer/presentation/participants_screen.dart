import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';
import 'participants_view_model.dart';

class ParticipantsScreen extends StatefulWidget {
  const ParticipantsScreen({
    required this.eventId,
    required this.firebaseReady,
    super.key,
  });
  final String eventId;
  final bool firebaseReady;

  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  // Sin Firebase no se crea: no hay reservas que consultar.
  late final ParticipantsViewModel? _viewModel = widget.firebaseReady
      ? ParticipantsViewModel(loadParticipants: _fetchParticipants)
      : null;

  Future<List<Participant>> _fetchParticipants() async {
    final rows = await FirestoreEventRepository(FirebaseFirestore.instance)
        .fetchParticipants(widget.eventId);
    return [
      for (final row in rows)
        Participant(
          userId: row['userId'] as String? ?? '',
          reservedAt: row['reservedAt'] is Timestamp
              ? (row['reservedAt'] as Timestamp).toDate()
              : null,
        ),
    ];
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
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/organizador'),
        title: const Text('Personas inscritas'),
      ),
      body: viewModel == null
          ? const Center(
              child: Text('Conecta Firebase para consultar las reservas.'),
            )
          : ResponsiveContent(
              maxWidth: 760,
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) => _body(viewModel),
              ),
            ),
    );
  }

  Widget _body(ParticipantsViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = viewModel.errorMessage;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error, textAlign: TextAlign.center),
              TextButton(
                onPressed: viewModel.load,
                child: const Text('Intentar de nuevo'),
              ),
            ],
          ),
        ),
      );
    }
    final participants = viewModel.participants;
    if (participants.isEmpty) {
      return const Center(
        child: Text(
          'Aún no hay reservas activas.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return ListView.separated(
      itemCount: participants.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final participant = participants[index];
        final date = participant.reservedAt;
        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppColors.elevated,
            child: Icon(Icons.person_outline, color: AppColors.accent),
          ),
          title: Text('Participante ${index + 1}'),
          subtitle: Text(
            date == null
                ? participant.userId
                : 'Reservó el ${date.day}/${date.month}/${date.year}',
          ),
        );
      },
    );
  }
}
