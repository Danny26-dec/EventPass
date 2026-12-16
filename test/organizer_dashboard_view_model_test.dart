import 'package:eventpass/features/events/data/firestore_event_repository.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/organizer/presentation/organizer_dashboard_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Events implements FirestoreEventRepository {
  final saved = <Event>[];
  final deleted = <String>[];
  String? lastOrganizer;

  @override
  Future<List<Event>> fetchOwned(String organizerId) async => List.of(saved);

  @override
  Future<void> create({
    required Event event,
    required String organizerId,
    bool publish = false,
  }) async {
    lastOrganizer = organizerId;
    saved.add(event);
  }

  @override
  Future<void> deleteDraftOrEmptyEvent(String eventId) async {
    deleted.add(eventId);
    saved.removeWhere((event) => event.id == eventId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Event _event(String id, String status, int reserved) => Event(
  id: id,
  title: 'Evento $id',
  category: 'Música',
  description: 'Encuentro',
  imageUrl: 'https://example.test/event.png',
  venue: id == 'a' ? 'La Paz' : 'El Alto',
  startsAt: DateTime(2020),
  capacity: 8,
  reservedCount: reserved,
  status: status,
  latitude: -16.5,
  longitude: -68.15,
);

void main() {
  late _Events events;
  late OrganizerDashboardViewModel model;

  setUp(() {
    events = _Events()
      ..saved.addAll([_event('a', 'published', 2), _event('b', 'draft', 0)]);
    model = OrganizerDashboardViewModel(
      userId: 'organizer-1',
      events: events,
      roleOf: (_) async => 'organizer',
      signOut: () async {},
    );
  });
  tearDown(() => model.dispose());

  test('combina búsqueda, estado y métricas de eventos propios', () async {
    await model.load();
    expect(
      (
        model.totalCount,
        model.publishedCount,
        model.draftCount,
        model.totalReserved,
      ),
      (2, 1, 1, 2),
    );
    model.setSearchQuery('  EL ALTO ');
    expect(model.visibleEvents.single.id, 'b');
    model.setStatusFilter('published');
    expect(model.visibleEvents, isEmpty);
    model.setSearchQuery('evento a');
    expect(model.visibleEvents.single.id, 'a');
  });

  test(
    'duplica como borrador del mismo organizador y conserva la ubicación',
    () async {
      await model.load();
      final original = model.events.first;
      expect(await model.duplicateEvent(original, () => 'copy'), isNull);
      final copy = model.events.singleWhere((event) => event.id == 'copy');
      expect(events.lastOrganizer, 'organizer-1');
      expect(copy.status, 'draft');
      expect(copy.reservedCount, 0);
      expect(
        (copy.latitude, copy.longitude),
        (original.latitude, original.longitude),
      );
      expect(copy.capacity, original.capacity);
      expect(copy.startsAt.isAfter(DateTime.now()), isTrue);
      expect(original.reservedCount, 2);
    },
  );

  test('elimina solo borradores que no tienen reservas', () async {
    await model.load();
    expect(await model.deleteDraft(model.events.first), isNotNull);
    expect(
      await model.deleteDraft(_event('with-reservations', 'draft', 1)),
      isNotNull,
    );
    expect(await model.deleteDraft(model.events.last), isNull);
    expect(events.deleted, ['b']);
    expect(model.events.single.id, 'a');
  });
}
