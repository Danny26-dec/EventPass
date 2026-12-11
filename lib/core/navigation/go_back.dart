import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Vuelve a la pantalla anterior. Si la pantalla se abrió con `context.go`
/// (no hay nada debajo en la pila), va a [fallback] en lugar de no hacer nada.
void goBack(BuildContext context, {String fallback = '/inicio'}) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}
