import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/navigation/app_route_observer.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../data/sample_events.dart';
import '../data/firestore_event_repository.dart';
import '../domain/event.dart';
import 'event_category_chips.dart';

class PopularEventsScreen extends StatefulWidget {
  const PopularEventsScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<PopularEventsScreen> createState() => _PopularEventsScreenState();
}

class _PopularEventsScreenState extends State<PopularEventsScreen>
    with RouteAware {
  String _category = 'Todo';
  String _query = '';
  late Future<List<Event>> _events;
  ModalRoute<void>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _events = widget.firebaseReady
        ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished()
        : Future.value(sampleEvents);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _subscribedRoute) {
      if (_subscribedRoute != null) appRouteObserver.unsubscribe(this);
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    setState(() {
      _events = FirestoreEventRepository(FirebaseFirestore.instance)
          .fetchPublished();
    });
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/inicio'),
        title: const Text('Eventos'),
      ),
      body: ResponsiveContent(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text(
              'Encuentra un plan para ti',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre o lugar',
              ),
            ),
            const SizedBox(height: 14),
            EventCategoryChips(
              selected: _category,
              onSelected: (category) => setState(() => _category = category),
            ),
            const SizedBox(height: 18),
            if (!widget.firebaseReady)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Catálogo de muestra',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            FutureBuilder<List<Event>>(
              future: _events,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(
                          () => _events = FirestoreEventRepository(
                            FirebaseFirestore.instance,
                          ).fetchPublished(),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final visibleEvents = (snapshot.data ?? []).where((event) {
                  final matchesCategory = EventCategoryChips.matches(
                    _category,
                    event.category,
                  );
                  final matchesSearch =
                      event.title.toLowerCase().contains(
                        _query.toLowerCase(),
                      ) ||
                      event.venue.toLowerCase().contains(_query.toLowerCase());
                  return matchesCategory && matchesSearch;
                }).toList();
                if (visibleEvents.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(
                      child: Text(
                        'No hay eventos publicados que coincidan con esta búsqueda y categoría.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final event in visibleEvents)
                      _EventListCard(event: event),
                  ],
                );
              },
            ),
          ],
        ),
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
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 122,
              height: 116,
              child: Image.network(
                event.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.elevated,
                  child: Icon(Icons.event),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.category.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 5),
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      event.venue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Entrada gratuita',
                      style: TextStyle(color: AppColors.accent, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
