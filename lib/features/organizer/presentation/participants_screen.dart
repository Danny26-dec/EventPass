import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../events/data/firestore_event_repository.dart';

class ParticipantsScreen extends StatelessWidget {
  const ParticipantsScreen({
    required this.eventId,
    required this.firebaseReady,
    super.key,
  });
  final String eventId;
  final bool firebaseReady;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const AppBackButton(fallbackLocation: '/organizador'),
      title: const Text('Personas inscritas'),
    ),
    body: !firebaseReady
        ? const Center(
            child: Text('Conecta Firebase para consultar las reservas.'),
          )
        : ResponsiveContent(
            maxWidth: 760,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: FirestoreEventRepository(FirebaseFirestore.instance)
                  .fetchParticipants(eventId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No se pudieron cargar las inscripciones: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                final participants = snapshot.data ?? [];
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
                    final reservedAt = participant['reservedAt'];
                    final date = reservedAt is Timestamp
                        ? reservedAt.toDate()
                        : null;
                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.elevated,
                        child: Icon(
                          Icons.person_outline,
                          color: AppColors.accent,
                        ),
                      ),
                      title: Text('Participante ${index + 1}'),
                      subtitle: Text(
                        date == null
                            ? participant['userId'] as String? ?? ''
                            : 'Reservó el ${date.day}/${date.month}/${date.year}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
  );
}
