import 'package:eventpass/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('explora la pantalla de bienvenida y el catálogo de muestra', (tester) async {
    await tester.pumpWidget(EventPassApp(firebaseReady: false));
    await tester.pumpAndSettle();
    expect(find.text('Tu próximo plan\nempieza aquí'), findsOneWidget);

    await tester.tap(find.text('Explorar eventos'));
    await tester.pumpAndSettle();

    expect(find.text('Encuentra tu\npróximo evento'), findsOneWidget);
    expect(find.textContaining('Vista de muestra'), findsOneWidget);
    expect(find.text('Festival de Colores'), findsOneWidget);
  });
}
