import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_theme.dart';
import '../data/sample_events.dart';
import '../data/firestore_event_repository.dart';
import '../domain/event.dart';

class PopularEventsScreen extends StatefulWidget {
  const PopularEventsScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<PopularEventsScreen> createState() => _PopularEventsScreenState();
}

class _PopularEventsScreenState extends State<PopularEventsScreen> {
  String _category = 'Todo';
  String _query = '';
  late Future<List<Event>> _events;

  @override
  void initState() {
    super.initState();
    _events = widget.firebaseReady ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished() : Future.value(sampleEvents);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Eventos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('Encuentra un plan para ti', style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Nombre o lugar'),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final category in const ['Todo', 'Música', 'Cine', 'Deportes'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(category), selected: _category == category, onSelected: (_) => setState(() => _category = category)),
                ),
            ]),
          ),
          const SizedBox(height: 18),
          if (!widget.firebaseReady) const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Catálogo de muestra', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 14.5))),
          FutureBuilder<List<Event>>(
            future: _events,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()));
              if (snapshot.hasError) return Center(child: TextButton(onPressed: () => setState(() => _events = FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished()), child: const Text('No se pudieron cargar los eventos · Reintentar')));
              final visibleEvents = (snapshot.data ?? []).where((event) {
                final matchesCategory = _category == 'Todo' || event.category == _category;
                final matchesSearch = event.title.toLowerCase().contains(_query.toLowerCase()) || event.venue.toLowerCase().contains(_query.toLowerCase());
                return matchesCategory && matchesSearch;
              }).toList();
              if (visibleEvents.isEmpty) return const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: Text('No hay eventos que coincidan.', style: TextStyle(color: AppColors.muted))));
              return Column(children: [for (final event in visibleEvents) _EventListCard(event: event)]);
            },
          ),
        ],
      ),
    );
  }
}

class _EventListCard extends StatelessWidget {
  const _EventListCard({required this.event});
  final Event event;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: InkWell(
          onTap: () => context.push('/eventos/${event.id}'),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              SizedBox(width: 122, height: 116, child: Image.network(event.imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.elevated, child: Icon(Icons.event)))),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(event.category.toUpperCase(), style: const TextStyle(color: AppColors.accent, fontSize: 13, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(event.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(event.venue, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 14.5)),
                    const SizedBox(height: 7),
                    const Text('Entrada gratuita', style: TextStyle(color: AppColors.accent, fontSize: 14.5)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}
