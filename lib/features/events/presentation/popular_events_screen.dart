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
import 'event_list_view_model.dart';

class PopularEventsScreen extends StatefulWidget {
  const PopularEventsScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<PopularEventsScreen> createState() => _PopularEventsScreenState();
}

class _PopularEventsScreenState extends State<PopularEventsScreen>
    with RouteAware {
  late final _events = EventListViewModel(
    loadEvents: widget.firebaseReady
        ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished
        : () async => sampleEvents,
  );
  ModalRoute<void>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _events.load();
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

  /// Al volver de otra pantalla se recargan los eventos.
  @override
  void didPopNext() => _events.load();

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _events.dispose();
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
        child: ListenableBuilder(
          listenable: _events,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              const Text(
                'Encuentra un plan para ti',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: _events.search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Nombre o lugar',
                ),
              ),
              const SizedBox(height: 14),
              EventCategoryChips(
                selected: _events.category,
                onSelected: _events.selectCategory,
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
              ..._results(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _results() {
    if (_events.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final error = _events.errorMessage;
    if (error != null) {
      return [
        Text(
          error,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
        TextButton.icon(
          onPressed: _events.load,
          icon: const Icon(Icons.refresh),
          label: const Text('Reintentar'),
        ),
      ];
    }
    final visibleEvents = _events.visibleEvents;
    if (visibleEvents.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 48),
          child: Center(
            child: Text(
              'No hay eventos publicados que coincidan con esta búsqueda y categoría.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ),
        ),
      ];
    }
    return [for (final event in visibleEvents) _EventListCard(event: event)];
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
