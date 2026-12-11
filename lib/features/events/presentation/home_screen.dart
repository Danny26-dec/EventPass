import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/firestore_event_repository.dart';
import '../data/sample_events.dart';
import '../domain/event.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.firebaseReady, super.key});
  final bool firebaseReady;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _category = 'Todo';
  late Future<List<Event>> _events;

  @override
  void initState() {
    super.initState();
    _events = _loadEvents();
  }

  Future<List<Event>> _loadEvents() => widget.firebaseReady
      ? FirestoreEventRepository(FirebaseFirestore.instance).fetchPublished()
      : Future.value(sampleEvents);

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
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
                sliver: SliverToBoxAdapter(child: _sectionTitle(context, 'Próximos eventos', 'Ver todos')),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                sliver: SliverToBoxAdapter(child: _featuredList(context)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                sliver: SliverToBoxAdapter(child: _sectionTitle(context, 'Para descubrir', 'Explorar')),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
                sliver: SliverToBoxAdapter(child: _popularRow(context)),
              ),
            ],
          ),
        ),
      );

  Widget _header(BuildContext context) => Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.elevated, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.location_on_outlined, color: AppColors.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Explorando', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted)),
              Text('La Paz, Bolivia', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
          IconButton(onPressed: () => context.push('/mapa'), icon: const Icon(Icons.map_outlined), tooltip: 'Mapa de eventos'),
          IconButton(onPressed: () => context.push('/favoritos'), icon: const Icon(Icons.favorite_border), tooltip: 'Mis favoritos'),
          IconButton(onPressed: () => context.push('/mis-entradas'), icon: const Icon(Icons.confirmation_number_outlined), tooltip: 'Mis entradas'),
          IconButton(onPressed: () => context.push('/organizador'), icon: const Icon(Icons.account_circle_outlined, size: 28), tooltip: 'Mi cuenta'),
        ],
      );

  Widget _sampleNotice() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.elevated, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border.withValues(alpha: .45))),
        child: const Row(children: [
          Icon(Icons.info_outline, color: AppColors.accent, size: 18),
          SizedBox(width: 9),
          Expanded(child: Text('Vista de muestra · conecta Firebase para cargar el catálogo real.', style: TextStyle(color: AppColors.muted, fontSize: 14.5))),
        ]),
      );

  Widget _intro(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Encuentra tu\npróximo evento', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.08)),
        const SizedBox(height: 15),
        TextField(
          readOnly: true,
          onTap: () => context.push('/eventos'),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Busca música, cine y más', suffixIcon: Icon(Icons.tune)),
        ),
      ]);

  Widget _categories() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final item in const [('Todo', Icons.auto_awesome), ('Música', Icons.music_note), ('Cine', Icons.movie_outlined), ('Deportes', Icons.sports_basketball_outlined)])
            Padding(
              padding: const EdgeInsets.only(right: 9),
              child: ChoiceChip(
                selected: _category == item.$1,
                label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(item.$2, size: 17), const SizedBox(width: 6), Text(item.$1)]),
                onSelected: (_) => setState(() => _category = item.$1),
              ),
            ),
        ]),
      );

  Widget _sectionTitle(BuildContext context, String title, String action) => Row(children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
        TextButton(onPressed: () => context.push('/eventos'), child: Text(action)),
      ]);

  Widget _featuredList(BuildContext context) => FutureBuilder<List<Event>>(
        future: _events,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
          if (snapshot.hasError) {
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.elevated, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('No se pudieron cargar los eventos.'),
                TextButton(onPressed: () => setState(() => _events = _loadEvents()), child: const Text('Intentar de nuevo')),
              ]),
            );
          }
          final events = (snapshot.data ?? []).where((event) => _category == 'Todo' || event.category == _category).toList();
          if (events.isEmpty) return const Text('Todavía no hay eventos publicados en esta categoría.', style: TextStyle(color: AppColors.muted));
          return Column(children: [for (final event in events.take(2)) _featuredCard(context, event)]);
        },
      );

  Widget _featuredCard(BuildContext context, Event event) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => context.push('/eventos/${event.id}'),
          child: Container(
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(22)),
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 170, width: double.infinity, child: _eventImage(event.imageUrl)),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 15),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(event.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                    Text('Gratis', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 7),
                  Text('${_date(event.startsAt)} · ${event.venue}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: Text('${event.remainingPlaces} cupos disponibles', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted))),
                    FilledButton.tonal(onPressed: () => context.push('/eventos/${event.id}'), child: const Text('Ver evento')),
                  ]),
                ]),
              ),
            ]),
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
                    child: Stack(fit: StackFit.expand, children: [
                      _eventImage(events[index].imageUrl),
                      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xDD160D2B)]))),
                      Positioned(left: 12, bottom: 13, right: 12, child: Text(events[index].title, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800))),
                    ]),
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
        errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.elevated, child: Center(child: Icon(Icons.event, size: 42, color: AppColors.muted))),
      );

  String _date(DateTime date) => '${date.day} ${_month(date.month)} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  String _month(int month) => const ['', 'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'][month];
}
