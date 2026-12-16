import 'package:eventpass/app/app.dart';
import 'package:eventpass/core/theme/app_theme.dart';
import 'package:eventpass/features/events/presentation/event_category_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('explora la pantalla de bienvenida y el catálogo de muestra', (
    tester,
  ) async {
    await tester.pumpWidget(EventPassApp(firebaseReady: false));
    await tester.pumpAndSettle();
    expect(find.text('Tu próximo plan\nempieza aquí'), findsOneWidget);

    await tester.tap(find.text('Explorar eventos'));
    await tester.pumpAndSettle();

    expect(find.text('Encuentra tu\npróximo evento'), findsOneWidget);
    expect(find.textContaining('Vista de muestra'), findsOneWidget);
    expect(find.text('Festival de Colores'), findsOneWidget);
    expect(find.byTooltip('Volver'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Tu próximo plan\nempieza aquí'), findsOneWidget);
  });

  testWidgets(
    'el botón de cuenta abre Mi cuenta y Eventos permite regresar a Inicio',
    (tester) async {
      await tester.pumpWidget(EventPassApp(firebaseReady: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar eventos'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mi cuenta'));
      await tester.pumpAndSettle();
      expect(find.text('Mi cuenta'), findsOneWidget);
      expect(
        find.text('Firebase no está disponible en esta ejecución.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Encuentra tu\npróximo evento'), findsOneWidget);

      await tester.tap(find.text('Ver todos'));
      await tester.pumpAndSettle();
      expect(find.text('Eventos'), findsOneWidget);
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Encuentra tu\npróximo evento'), findsOneWidget);
    },
  );

  testWidgets(
    'registro e inicio de sesión permiten mostrar u ocultar la contraseña',
    (tester) async {
      await tester.pumpWidget(EventPassApp(firebaseReady: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya tengo una cuenta · Iniciar sesión'));
      await tester.pumpAndSettle();

      var passwordField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(TextField),
        ),
      );
      expect(passwordField.obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pumpAndSettle();
      passwordField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(TextField),
        ),
      );
      expect(passwordField.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      final createAccountLink = find.text('¿No tienes cuenta? Crear cuenta');
      await tester.scrollUntilVisible(
        createAccountLink,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(createAccountLink);
      await tester.pumpAndSettle();
      passwordField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(TextField),
        ),
      );
      expect(passwordField.obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pumpAndSettle();
      passwordField = tester.widget<TextField>(
        find.descendant(
          of: find.byType(TextFormField).last,
          matching: find.byType(TextField),
        ),
      );
      expect(passwordField.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    },
  );

  testWidgets('el registro exige una selección entre los dos roles', (
    tester,
  ) async {
    await tester.pumpWidget(EventPassApp(firebaseReady: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya tengo una cuenta · Iniciar sesión'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('¿No tienes cuenta? Crear cuenta'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('¿No tienes cuenta? Crear cuenta'));
    await tester.pumpAndSettle();

    var roleField = tester.widget<DropdownButtonFormField<String>>(
      find.byKey(const Key('registration-role')),
    );
    expect(roleField.initialValue, isNull);
    await tester.tap(find.byKey(const Key('registration-role')));
    await tester.pumpAndSettle();
    expect(find.text('Participante'), findsOneWidget);
    expect(find.text('Organizador'), findsOneWidget);
    await tester.tap(find.text('Organizador').last);
    await tester.pumpAndSettle();
    roleField = tester.widget<DropdownButtonFormField<String>>(
      find.byKey(const Key('registration-role')),
    );
    expect(roleField.initialValue, 'organizer');
  });

  testWidgets(
    'los formularios conservan un ancho legible en una ventana web amplia',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(EventPassApp(firebaseReady: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya tengo una cuenta · Iniciar sesión'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(TextFormField).first).width,
        lessThanOrEqualTo(500),
      );
    },
  );

  test('las categorías normalizan acentos y sinónimos comunes', () {
    expect(EventCategoryChips.matches('Música', 'Musica'), isTrue);
    expect(EventCategoryChips.matches('Música', 'music'), isTrue);
    expect(EventCategoryChips.matches('Cine', 'Movies'), isTrue);
    expect(EventCategoryChips.matches('Deportes', 'sports'), isTrue);
    expect(EventCategoryChips.matches('Todo', 'Comunidad'), isTrue);
  });

  testWidgets(
    'la categoría Todo mantiene contraste alto en estado seleccionado',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: EventCategoryChips(selected: 'Todo', onSelected: (_) {}),
          ),
        ),
      );
      final selectedChip = tester.widget<ChoiceChip>(
        find.byType(ChoiceChip).first,
      );
      expect(selectedChip.selectedColor, AppColors.accent);
      expect(selectedChip.labelStyle?.color, AppColors.background);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.auto_awesome)).color,
        AppColors.background,
      );
    },
  );
}
