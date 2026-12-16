import 'dart:typed_data';

import 'package:eventpass/core/errors/app_exception.dart';
import 'package:eventpass/features/favorites/data/eventpass_database.dart';
import 'package:eventpass/features/favorites/data/favorite_events_repository.dart';
import 'package:eventpass/features/events/domain/event.dart';
import 'package:eventpass/features/favorites/presentation/favorites_screen.dart';
import 'package:eventpass/features/favorites/presentation/favorites_view_model.dart';
import 'package:eventpass/features/map/presentation/event_map_view_model.dart';
import 'package:eventpass/features/media/data/cloudinary_uploader.dart';
import 'package:eventpass/features/tickets/data/digital_tickets_repository.dart';
import 'package:eventpass/features/tickets/presentation/digital_ticket_card.dart';
import 'package:eventpass/features/tickets/presentation/my_tickets_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DigitalTicket _ticket({String userId = 'user-123', String status = 'reserved', String eventId = 'festival-colores'}) => DigitalTicket(
      ticketId: '$eventId-$userId',
      eventId: eventId,
      userId: userId,
      eventTitle: 'Festival de Colores',
      venue: 'La Paz',
      startsAt: DateTime(2026, 12, 18),
      reservedAt: DateTime(2026, 12, 1),
      status: status,
    );

FavoriteEventRecord _favorite(String userId, String eventId) => FavoriteEventRecord(
      userId: userId,
      eventId: eventId,
      title: 'Evento $eventId',
      imageUrl: 'https://example.com/$eventId.jpg',
      venue: 'La Paz',
      startsAt: DateTime(2026, 12, 20),
    );

void main() {
  sqfliteFfiInit();
  late EventPassDatabase database;

  setUp(() => database = EventPassDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath));
  tearDown(() => database.close());

  group('Favoritos en SQLite', () {
    test('se guardan, se consultan y se quitan', () async {
      final repository = FavoriteEventsRepository(database);
      await repository.save(_favorite('ana', 'festival-colores'));

      expect(await repository.contains(userId: 'ana', eventId: 'festival-colores'), isTrue);
      expect((await repository.listFor('ana')).single.title, 'Evento festival-colores');

      await repository.remove(userId: 'ana', eventId: 'festival-colores');
      expect(await repository.listFor('ana'), isEmpty);
    });

    test('cada cuenta ve solo sus propios favoritos', () async {
      final repository = FavoriteEventsRepository(database);
      await repository.save(_favorite('ana', 'festival-colores'));
      await repository.save(_favorite('luis', 'cine-al-aire-libre'));

      expect((await repository.listFor('ana')).map((f) => f.eventId), ['festival-colores']);
      expect((await repository.listFor('luis')).map((f) => f.eventId), ['cine-al-aire-libre']);
      expect(await repository.contains(userId: 'luis', eventId: 'festival-colores'), isFalse);
    });

    test('guardar dos veces el mismo evento no lo duplica', () async {
      final repository = FavoriteEventsRepository(database);
      await repository.save(_favorite('ana', 'festival-colores'));
      await repository.save(_favorite('ana', 'festival-colores'));
      expect(await repository.listFor('ana'), hasLength(1));
    });
  });

  group('Entradas digitales e historial', () {
    test('la entrada expone un código estable para el QR', () {
      expect(_ticket().qrPayload, 'eventpass://ticket/festival-colores-user-123');
    });

    test('el historial es por usuario y refleja la cancelación', () async {
      final repository = DigitalTicketsRepository(database);
      await repository.cacheReservation(_ticket(userId: 'ana'));
      await repository.cacheReservation(_ticket(userId: 'luis'));

      await repository.updateStatus(eventId: 'festival-colores', userId: 'ana', status: 'cancelled');

      final ana = await repository.historyFor('ana');
      expect(ana.single.status, 'cancelled');
      expect((await repository.historyFor('luis')).single.status, 'reserved');
    });

    test('rechaza estados desconocidos', () async {
      final repository = DigitalTicketsRepository(database);
      expect(() => repository.updateStatus(eventId: 'x', userId: 'ana', status: 'used'), throwsArgumentError);
    });

    testWidgets('una reserva vigente muestra el QR', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: DigitalTicketCard(ticket: _ticket()))));
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.textContaining('Vigente'), findsOneWidget);
    });

    testWidgets('una reserva cancelada no muestra el QR', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: DigitalTicketCard(ticket: _ticket(status: 'cancelled')))));
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Esta reserva está cancelada.'), findsOneWidget);
    });
  });

  group('Subida de fotografías a Cloudinary', () {
    Future<Uri> upload(CloudinaryUploader uploader, {Uint8List? bytes, String fileName = 'foto.jpg'}) => uploader.upload(
          bytes: bytes ?? Uint8List.fromList([1, 2, 3]),
          fileName: fileName,
          cloudName: 'demo',
          unsignedUploadPreset: 'eventos',
          folder: 'eventpass',
        );

    test('rechaza una imagen vacía', () async {
      await expectLater(upload(CloudinaryUploader(), bytes: Uint8List(0)), throwsA(isA<AppException>()));
    });

    test('rechaza archivos que no son imágenes permitidas', () async {
      await expectLater(upload(CloudinaryUploader(), fileName: 'documento.pdf'), throwsA(isA<AppException>()));
    });

    test('rechaza imágenes de más de 5 MB', () async {
      await expectLater(upload(CloudinaryUploader(), bytes: Uint8List(CloudinaryUploader.maxBytes + 1)), throwsA(isA<AppException>()));
    });

    test('devuelve la URL HTTPS y envía el preset y la carpeta', () async {
      late http.BaseRequest sent;
      final client = MockClient.streaming((request, bodyStream) async {
        sent = request;
        final body = String.fromCharCodes(await bodyStream.expand((chunk) => chunk).toList());
        expect(body, contains('eventos'));
        expect(body, contains('eventpass'));
        return http.StreamedResponse(Stream.value('{"secure_url":"https://res.cloudinary.com/demo/image/upload/foto.jpg"}'.codeUnits), 200);
      });

      final url = await upload(CloudinaryUploader(client: client));

      expect(sent.url.path, '/v1_1/demo/image/upload');
      expect(url.toString(), 'https://res.cloudinary.com/demo/image/upload/foto.jpg');
    });

    test('un error de Cloudinary se convierte en un mensaje claro', () async {
      final client = MockClient((_) async => http.Response('{"error":{"message":"Upload preset not found"}}', 400));
      await expectLater(
        upload(CloudinaryUploader(client: client)),
        throwsA(isA<AppException>().having((e) => e.message, 'message', contains('HTTP 400'))),
      );
    });
  });

  group('ViewModels de Romina', () {
    test('FavoritesViewModel carga y quita favoritos de la cuenta', () async {
      final repository = FavoriteEventsRepository(database);
      await repository.save(_favorite('ana', 'festival-colores'));
      final viewModel = FavoritesViewModel(userId: 'ana', repository: repository);

      await viewModel.load();
      expect(viewModel.favorites.single.eventId, 'festival-colores');

      expect(await viewModel.remove(viewModel.favorites.single), isNull);
      expect(viewModel.favorites, isEmpty);
      expect(await repository.listFor('ana'), isEmpty);
    });

    test('FavoritesViewModel pide iniciar sesión si no hay cuenta', () async {
      final viewModel = FavoritesViewModel(userId: null, repository: FavoriteEventsRepository(database));
      await viewModel.load();
      expect(viewModel.needsLogin, isTrue);
      expect(viewModel.favorites, isEmpty);
    });

    test('EventMapViewModel deja solo eventos con ubicación y recuerda el seleccionado', () async {
      Event event(String id, {double? latitude, double? longitude}) => Event(
            id: id, title: id, category: 'Música', description: '', imageUrl: 'https://example.com/$id.jpg', venue: 'La Paz',
            startsAt: DateTime(2026, 12, 20), capacity: 10, reservedCount: 0, latitude: latitude, longitude: longitude,
          );
      final viewModel = EventMapViewModel(loadEvents: () async => [event('con-mapa', latitude: -16.5, longitude: -68.1), event('sin-mapa')]);

      await viewModel.load();
      expect(viewModel.mappedEvents.map((e) => e.id), ['con-mapa']);

      viewModel.select(viewModel.mappedEvents.first);
      expect(viewModel.selected?.id, 'con-mapa');
      viewModel.select(null);
      expect(viewModel.selected, isNull);
    });

    test('EventMapViewModel avisa cuando no se pudieron cargar los eventos', () async {
      final viewModel = EventMapViewModel(loadEvents: () async => throw Exception('sin red'));
      await viewModel.load();
      expect(viewModel.loadFailed, isTrue);
    });

    test('MyTicketsViewModel muestra el historial y marca sin conexión si falla la sincronización', () async {
      final tickets = DigitalTicketsRepository(database);
      await tickets.cacheReservation(_ticket(userId: 'ana'));
      final viewModel = MyTicketsViewModel(
        userId: 'ana',
        tickets: tickets,
        syncReservation: ({required eventId, required userId}) async => throw Exception('sin red'),
      );

      await viewModel.load();
      expect(viewModel.tickets.single.eventTitle, 'Festival de Colores');
      expect(viewModel.offline, isTrue);
      expect(viewModel.loadFailed, isFalse);
    });

    test('MyTicketsViewModel aplica el estado que llega de Firestore', () async {
      final tickets = DigitalTicketsRepository(database);
      await tickets.cacheReservation(_ticket(userId: 'ana'));
      final viewModel = MyTicketsViewModel(
        userId: 'ana',
        tickets: tickets,
        syncReservation: ({required eventId, required userId}) => tickets.updateStatus(eventId: eventId, userId: userId, status: 'cancelled'),
      );

      await viewModel.load();
      expect(viewModel.tickets.single.status, 'cancelled');
      expect(viewModel.offline, isFalse);
    });
  });

  testWidgets('la pantalla de favoritos lista y quita eventos guardados', (tester) async {
    // SQLite responde fuera del reloj falso de las pruebas: se le da tiempo real.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    final repository = FavoriteEventsRepository(database);
    await tester.runAsync(() => repository.save(_favorite('usuario-de-muestra', 'festival-colores')));

    await tester.pumpWidget(MaterialApp(home: FavoritesScreen(firebaseReady: false, repository: repository)));
    await settle();
    expect(find.text('Evento festival-colores'), findsOneWidget);

    await tester.tap(find.byTooltip('Quitar de favoritos'));
    await settle();
    expect(find.textContaining('Aún no guardaste eventos'), findsOneWidget);
  });
}
