import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/data/sample_events.dart';
import '../../events/domain/event.dart';

class EventMapScreen extends StatefulWidget {
  const EventMapScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<EventMapScreen> createState() => _EventMapScreenState();
}

class _EventMapScreenState extends State<EventMapScreen> {
  late Future<List<Event>> _events;

  @override
  void initState() {
    super.initState();
    _events = _loadEvents();
  }

  Future<List<Event>> _loadEvents() => widget.firebaseReady ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished() : Future.value(sampleEvents);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Eventos en el mapa')),
    body: SafeArea(
      top: false,
      child: FutureBuilder<List<Event>>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No se pudieron cargar los eventos.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _events = _loadEvents();
                    }),
                    child: const Text('Intentar de nuevo'),
                  ),
                ],
              ),
            );
          }
          final mappedEvents = (snapshot.data ?? []).where((event) => event.latitude != null && event.longitude != null).toList();
          return Stack(
            children: [
              FlutterMap(
                options: const MapOptions(initialCenter: LatLng(-16.505, -68.13), initialZoom: 12.5),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'edu.eventpass.eventpass'),
                  MarkerLayer(
                    markers: mappedEvents
                        .map(
                          (event) => Marker(
                            point: LatLng(event.latitude!, event.longitude!),
                            width: 48,
                            height: 48,
                            child: GestureDetector(
                              onTap: () => context.push('/eventos/${event.id}'),
                              child: Tooltip(
                                message: event.title,
                                child: const Icon(Icons.location_on, color: AppColors.accent, size: 42),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
                ],
              ),
              // Los avisos van arriba para no tapar la atribución de OpenStreetMap.
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [if (!widget.firebaseReady) const _MapNotice('Mapa con datos de muestra'), if (mappedEvents.isEmpty) const _MapNotice('Aún no hay eventos con ubicación.')],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _MapNotice extends StatelessWidget {
  const _MapNotice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(10), child: Text(text)),
  );
}
