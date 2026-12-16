import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/events/presentation/event_detail_view_model.dart';
import 'package:eventpass/features/events/presentation/event_list_view_model.dart';
import 'package:eventpass/features/favorites/data/eventpass_database.dart';
import 'package:eventpass/features/favorites/data/favorite_events_repository.dart';
import 'package:eventpass/features/organizer/presentation/organizer_event_form_view_model.dart';
import 'package:eventpass/features/profile/domain/account_profile.dart';
import 'package:eventpass/features/profile/presentation/profile_view_model.dart';
import 'package:eventpass/features/organizer/presentation/participants_view_model.dart';
import 'package:eventpass/features/reservations/data/firestore_reservation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Event _event(
  String id, {
  String category = 'Música',
  String venue = 'La Paz',
}) => Event(
  id: id,
  title: 'Evento $id',
  category: category,
  description: '',
  imageUrl: 'https://example.com/$id.jpg',
  venue: venue,
  startsAt: DateTime(2026, 12, 20),
  capacity: 10,
  reservedCount: 0,
);

/// Reservas en memoria, para probar el detalle sin Firebase.
class _FakeReservations implements FirestoreReservationService {
  final reserved = <String>{};
  bool failNext = false;

  @override
  Future<void> reserve({
    required String eventId,
    required String userId,
  }) async {
    if (failNext) throw Exception('sin red');
    reserved.add('$eventId/$userId');
  }

  @override
  Future<void> cancel({
    required String eventId,
    required String userId,
  }) async => reserved.remove('$eventId/$userId');

  @override
  Future<String?> statusFor({
    required String eventId,
    required String userId,
  }) async => reserved.contains('$eventId/$userId') ? 'reserved' : null;
}

void main() {
  group('EventListViewModel (Inicio y Eventos)', () {
    test('filtra por categoría y por texto', () async {
      final viewModel = EventListViewModel(
        loadEvents: () async => [
          _event('a', category: 'Música', venue: 'Teatro Municipal'),
          _event('b', category: 'Cine', venue: 'Cine Center'),
        ],
      );
      await viewModel.load();
      expect(viewModel.visibleEvents, hasLength(2));

      viewModel.selectCategory('Cine');
      expect(viewModel.visibleEvents.single.id, 'b');

      viewModel.selectCategory('Todo');
      viewModel.search('  teatro ');
      expect(viewModel.visibleEvents.single.id, 'a');
    });

    test('"Intentar de nuevo" vuelve a cargar después de un fallo', () async {
      var attempts = 0;
      final viewModel = EventListViewModel(
        loadEvents: () async {
          attempts++;
          if (attempts == 1) throw Exception('sin red');
          return [_event('a')];
        },
      );

      await viewModel.load();
      expect(viewModel.errorMessage, isNotNull);

      await viewModel.load();
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.events.single.id, 'a');
    });
  });

  group('ProfileViewModel (Mi cuenta)', () {
    test('carga el perfil y permite cerrar sesión', () async {
      var signedOut = false;
      final viewModel = ProfileViewModel(
        loadProfile: () async =>
            const AccountProfile(email: 'ana@example.com', role: 'participant'),
        signOut: () async => signedOut = true,
      );
      await viewModel.load();
      expect(viewModel.profile?.roleLabel, 'Participante');

      await viewModel.signOut();
      expect(signedOut, isTrue);
    });

    test('"Reintentar" vuelve a cargar después de un fallo', () async {
      var attempts = 0;
      final viewModel = ProfileViewModel(
        loadProfile: () async {
          attempts++;
          if (attempts == 1) throw Exception('sin red');
          return const AccountProfile(
            email: 'ana@example.com',
            role: 'organizer',
          );
        },
        signOut: () async {},
      );
      await viewModel.load();
      expect(viewModel.errorMessage, isNotNull);

      await viewModel.load();
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.profile?.roleLabel, 'Organizador');
    });
  });

  group('EventDetailViewModel', () {
    sqfliteFfiInit();
    late EventPassDatabase database;
    setUp(
      () => database = EventPassDatabase(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      ),
    );
    tearDown(() => database.close());

    EventDetailViewModel detail({
      String? userId = 'ana',
      _FakeReservations? reservations,
      String role = 'participant',
    }) => EventDetailViewModel(
      eventId: 'festival',
      currentUserId: () => userId,
      loadEvent: () async => _event('festival'),
      favorites: FavoriteEventsRepository(database),
      reservations: reservations,
      roleOf: (_) async => role,
      syncTicket: null,
    );

    test('carga el evento y guarda o quita el favorito', () async {
      final viewModel = detail();
      await viewModel.load();
      expect(viewModel.event?.id, 'festival');
      expect(viewModel.isFavorite, isFalse);

      expect(await viewModel.toggleFavorite(), 'Guardado en tus favoritos.');
      expect(viewModel.isFavorite, isTrue);
      expect(
        await FavoriteEventsRepository(database)
            .contains(userId: 'ana', eventId: 'festival'),
        isTrue,
      );

      expect(await viewModel.toggleFavorite(), 'Quitado de tus favoritos.');
      expect(viewModel.isFavorite, isFalse);
    });

    test('sin sesión pide iniciar sesión para el favorito', () async {
      final viewModel = detail(userId: null);
      await viewModel.load();
      expect(
        await viewModel.toggleFavorite(),
        'Inicia sesión para guardar favoritos.',
      );
    });

    test('reserva, cancela y muestra el error si falla', () async {
      final reservations = _FakeReservations();
      final viewModel = detail(reservations: reservations);
      await viewModel.load();
      expect(viewModel.canReserve, isTrue);

      expect(
        await viewModel.reserve(),
        '¡Tu entrada gratuita quedó reservada!',
      );
      expect(viewModel.isReserved, isTrue);

      expect(await viewModel.cancelReservation(), 'Se canceló tu reserva.');
      expect(viewModel.isReserved, isFalse);

      reservations.failNext = true;
      expect(await viewModel.reserve(), startsWith('No se pudo reservar'));
      expect(viewModel.isReserved, isFalse);
      expect(viewModel.isBusy, isFalse);
    });

    test('sin Firebase no se puede reservar', () async {
      final viewModel = detail();
      await viewModel.load();
      expect(viewModel.canReserve, isFalse);
    });

    test('un organizador no puede reservar', () async {
      final viewModel = detail(
        reservations: _FakeReservations(),
        role: 'organizer',
      );
      await viewModel.load();
      expect(viewModel.canReserve, isFalse);
    });

    test('sin sesión el botón lleva a iniciar sesión', () async {
      final viewModel = detail(userId: null, reservations: _FakeReservations());
      await viewModel.load();
      expect(viewModel.canReserve, isTrue);
      expect(
        await viewModel.reserve(),
        'Inicia sesión para reservar tu entrada.',
      );
    });
  });

  group('Validaciones del formulario del organizador', () {
    test('campos obligatorios, foto HTTPS y coordenadas', () {
      expect(OrganizerEventFormViewModel.requiredField('  '), isNotNull);
      expect(OrganizerEventFormViewModel.requiredField('Concierto'), isNull);
      expect(
        OrganizerEventFormViewModel.imageUrlError('http://foto.jpg'),
        isNotNull,
      );
      expect(
        OrganizerEventFormViewModel.imageUrlError(
          'https://res.cloudinary.com/foto.jpg',
        ),
        isNull,
      );
      expect(OrganizerEventFormViewModel.coordinateError('', -90, 90), isNull);
      expect(
        OrganizerEventFormViewModel.coordinateError('-16.5', -90, 90),
        isNull,
      );
      expect(
        OrganizerEventFormViewModel.coordinateError('120', -90, 90),
        isNotNull,
      );
      expect(
        OrganizerEventFormViewModel.coordinateError('abc', -90, 90),
        isNotNull,
      );
    });
  });

  group('ParticipantsViewModel', () {
    test('lista a los inscritos', () async {
      final viewModel = ParticipantsViewModel(
        loadReservations: () async => [
          {
            'userId': 'u1',
            'reservedAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
          },
          {'userId': 'u2'},
        ],
      );
      await viewModel.load();
      expect(viewModel.participants.map((p) => p.userId), ['u1', 'u2']);
      expect(viewModel.participants.first.reservedAt, DateTime(2026, 12, 1));
      expect(viewModel.participants.last.reservedAt, isNull);
    });

    test('muestra un mensaje claro si falla', () async {
      final viewModel = ParticipantsViewModel(
        loadReservations: () async => throw Exception('permiso denegado'),
      );
      await viewModel.load();
      expect(
        viewModel.errorMessage,
        'No se pudieron cargar las inscripciones.',
      );
    });
  });
}
