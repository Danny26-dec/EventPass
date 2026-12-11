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
  Event? _selected;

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
          final selected = _selected;
          return Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: mappedEvents.length == 1 ? LatLng(mappedEvents.first.latitude!, mappedEvents.first.longitude!) : const LatLng(-16.505, -68.13),
                  initialZoom: 12.5,
                  // Encuadra todos los eventos para que ningún marcador quede cortado.
                  initialCameraFit: mappedEvents.length < 2
                      ? null
                      : CameraFit.coordinates(
                          coordinates: [for (final event in mappedEvents) LatLng(event.latitude!, event.longitude!)],
                          padding: const EdgeInsets.fromLTRB(60, 120, 60, 80),
                          maxZoom: 15,
                        ),
                  // Tocar el mapa fuera de un marcador cierra la tarjeta del evento.
                  onTap: (_, _) => setState(() => _selected = null),
                ),
                children: [
                  TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'edu.eventpass.eventpass'),
                  MarkerLayer(
                    markers: [
                      for (final event in mappedEvents)
                        Marker(
                          point: LatLng(event.latitude!, event.longitude!),
                          width: 64,
                          height: 64,
                          // La punta del pin queda justo sobre la coordenada.
                          alignment: Alignment.topCenter,
                          child: GestureDetector(
                            onTap: () => setState(() => _selected = event),
                            child: _EventPin(selected: selected?.id == event.id, label: event.title),
                          ),
                        ),
                    ],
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
                    children: [
                      if (!widget.firebaseReady) const _MapNotice('Mapa con datos de muestra · toca un marcador'),
                      if (mappedEvents.isEmpty) const _MapNotice('Aún no hay eventos con ubicación.'),
                    ],
                  ),
                ),
              ),
              if (selected != null)
                Positioned(
                  left: 12,
                  right: 12,
                  // Deja libre la franja de la atribución de OpenStreetMap.
                  bottom: 40,
                  child: _SelectedEventCard(event: selected, onOpen: () => context.push('/eventos/${selected.id}')),
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Pin morado con borde blanco: se distingue sobre los tonos claros del mapa.
/// El seleccionado se agranda y se pinta en lima.
class _EventPin extends StatelessWidget {
  const _EventPin({required this.selected, required this.label});
  final bool selected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 62.0 : 50.0;
    return Semantics(
      button: true,
      label: 'Evento: $label',
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Icon(Icons.location_on, size: size + 6, color: Colors.white, shadows: const [Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2))]),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(Icons.location_on, size: size, color: selected ? AppColors.accent : AppColors.background),
          ),
          Padding(
            padding: EdgeInsets.only(top: size * .24),
            child: Icon(Icons.local_activity, size: size * .34, color: selected ? AppColors.background : AppColors.accent),
          ),
        ],
      ),
    );
  }
}

class _SelectedEventCard extends StatelessWidget {
  const _SelectedEventCard({required this.event, required this.onOpen});
  final Event event;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final date = event.startsAt;
    final time = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return Material(
      color: AppColors.background,
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(event.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${date.day}/${date.month}/${date.year} · $time', style: const TextStyle(color: AppColors.muted)),
            Text(event.venue, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: onOpen, child: const Text('Ver evento'))),
          ],
        ),
      ),
    );
  }
}

class _MapNotice extends StatelessWidget {
  const _MapNotice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    elevation: 4,
    borderRadius: BorderRadius.circular(14),
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Text(text)),
  );
}
