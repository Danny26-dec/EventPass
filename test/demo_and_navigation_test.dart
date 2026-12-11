import 'package:eventpass/core/navigation/go_back.dart';
import 'package:eventpass/features/organizer/data/demo_events.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('Eventos de demostración', () {
    final now = DateTime(2026, 12, 11, 12);
    final events = demoEvents(now: now);

    test('tienen identificadores únicos', () {
      expect(events.map((e) => e.id).toSet(), hasLength(events.length));
    });

    test('son futuros, con cupos, foto HTTPS y ubicación para el mapa', () {
      for (final event in events) {
        expect(event.startsAt.isAfter(now), isTrue, reason: event.id);
        expect(event.capacity, greaterThan(0), reason: event.id);
        expect(Uri.parse(event.imageUrl).scheme, 'https', reason: event.id);
        expect(event.latitude, isNotNull, reason: event.id);
        expect(event.longitude, isNotNull, reason: event.id);
      }
    });

    test('cubren todas las categorías del formulario', () {
      expect(events.map((e) => e.category).toSet(), containsAll(['Música', 'Cine', 'Deportes', 'Cultura', 'Comunidad']));
    });
  });

  group('Botón de volver', () {
    Widget app(String initialLocation) => MaterialApp.router(
          routerConfig: GoRouter(initialLocation: initialLocation, routes: [
            GoRoute(path: '/inicio', builder: (context, _) => Scaffold(body: Column(children: [const Text('Inicio'), TextButton(onPressed: () => context.push('/ingresar'), child: const Text('Abrir'))]))),
            GoRoute(path: '/ingresar', builder: (context, _) => Scaffold(body: TextButton(onPressed: () => goBack(context), child: const Text('Volver')))),
          ]),
        );

    testWidgets('si la pantalla se abrió sola, va a la pantalla de respaldo', (tester) async {
      await tester.pumpWidget(app('/ingresar'));
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('si hay una pantalla anterior, vuelve a ella', (tester) async {
      await tester.pumpWidget(app('/inicio'));
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
    });
  });
}
