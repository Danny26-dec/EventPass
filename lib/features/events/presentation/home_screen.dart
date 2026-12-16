import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/navigation/app_route_observer.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/responsive_content.dart';
import '../data/firestore_event_repository.dart';
import '../data/sample_events.dart';
import '../domain/event.dart';
import 'event_category_chips.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  String _category = 'Todo';
  late Future<List<Event>> _events;
  ModalRoute<void>? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    _events = _loadEvents();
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
      _events = _loadEvents();
    });
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<List<Event>> _loadEvents() => widget.firebaseReady
      ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished()
      : Future.value(sampleEvents);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ResponsiveContent(
        maxWidth: 900,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(child: _header(context)),
            ),
            if (!widget.firebaseReady)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                sliver: SliverToBoxAdapter(child: _sampleNotice()),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(child: _intro(context)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(child: _categories()),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _sectionTitle(context, 'Próximos eventos', 'Ver todos'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              sliver: SliverToBoxAdapter(child: _featuredList(context)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              sliver: SliverToBoxAdapter(
                child: _sectionTitle(context, 'Para descubrir', 'Explorar'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
              sliver: SliverToBoxAdapter(child: _popularRow(context)),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) => Row(
    children: [
      const AppBackButton(fallbackLocation: '/'),
      const SizedBox(width: 2),
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.location_on_outlined, color: AppColors.accent),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explorando',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
            Text(
              'La Paz, Bolivia',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      PopupMenuButton<String>(
        tooltip: 'Mapa, favoritos y entradas',
        icon: const Icon(Icons.apps),
        onSelected: (path) => context.push(path),
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: '/mapa',
            child: ListTile(
              leading: Icon(Icons.map_outlined),
              title: Text('Mapa de eventos'),
            ),
          ),
          PopupMenuItem(
            value: '/favoritos',
            child: ListTile(
              leading: Icon(Icons.favorite_border),
              title: Text('Mis favoritos'),
            ),
          ),
          PopupMenuItem(
            value: '/mis-entradas',
            child: ListTile(
              leading: Icon(Icons.qr_code),
              title: Text('Mis entradas'),
            ),
          ),
        ],
      ),
      IconButton(
        onPressed: () => context.push('/perfil'),
        icon: const Icon(Icons.account_circle_outlined, size: 28),
        tooltip: 'Mi cuenta',
      ),
    ],
  );

  Widget _sampleNotice() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.elevated,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border.withValues(alpha: .45)),
    ),
    child: const Row(
      children: [
        Icon(Icons.info_outline, color: AppColors.accent, size: 18),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Vista de muestra · conecta Firebase para cargar el catálogo real.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
      ],
    ),
  );

  Widget _intro(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Encuentra tu\npróximo evento',
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w800, height: 1.08),
      ),
      const SizedBox(height: 15),
      TextField(
        readOnly: true,
        onTap: () => context.push('/eventos'),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Busca música, cine y más',
          suffixIcon: Icon(Icons.tune),
        ),
      ),
    ],
  );

  Widget _categories() => EventCategoryChips(
    selected: _category,
    onSelected: (category) => setState(() => _category = category),
  );

  Widget _sectionTitle(BuildContext context, String title, String action) =>
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          TextButton(
            onPressed: () => context.push('/eventos'),
            child: Text(action),
          ),
        ],
      );

  Widget _featuredList(BuildContext context) => FutureBuilder<List<Event>>(
    future: _events,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        );
      }
      if (snapshot.hasError) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.elevated,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                snapshot.error.toString(),
                style: const TextStyle(color: AppColors.muted),
              ),
              TextButton(
                onPressed: () => setState(() => _events = _loadEvents()),
                child: const Text('Intentar de nuevo'),
              ),
            ],
          ),
        );
      }
      final events = (snapshot.data ?? [])
          .where(
            (event) => EventCategoryChips.matches(_category, event.category),
          )
          .toList();
      if (events.isEmpty) {
        return const Text(
          'Aún no hay eventos publicados. Cuando se publique uno, aparecerá aquí.',
          style: TextStyle(color: AppColors.muted),
        );
      }
      return Column(
        children: [
          for (final event in events.take(2)) _featuredCard(context, event),
        ],
      );
    },
  );

  Widget _featuredCard(BuildContext context, Event event) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => context.push('/eventos/${event.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 170,
              width: double.infinity,
              child: _eventImage(event.imageUrl),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        'Gratis',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 7),
                  Text(
                    '${_date(event.startsAt)} · ${event.venue}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${event.remainingPlaces} cupos disponibles',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () => context.push('/eventos/${event.id}'),
                        child: const Text('Ver evento'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _popularRow(BuildContext context) => FutureBuilder<List<Event>>(
    future: _events,
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <Event>[];
      return SizedBox(
        height: 185,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: events.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) => SizedBox(
            width: 205,
            child: InkWell(
              onTap: () => context.push('/eventos/${events[index].id}'),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _eventImage(events[index].imageUrl),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xDD160D2B)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 13,
                      right: 12,
                      child: Text(
                        events[index].title,
                        maxLines: 2,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _eventImage(String url) => Image.network(
    url,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const ColoredBox(
      color: AppColors.elevated,
      child: Center(child: Icon(Icons.event, size: 42, color: AppColors.muted)),
    ),
  );

  String _date(DateTime date) =>
      '${date.day} ${_month(date.month)} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  String _month(int month) => const [
    '',
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ][month];
}
