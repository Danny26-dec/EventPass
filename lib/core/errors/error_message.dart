import 'app_exception.dart';

/// Convierte cualquier error en un texto que se puede mostrar al usuario.
/// Los `AppException` ya traen un mensaje en español; el resto (fallos de red,
/// permisos de Firestore, etc.) se reemplaza por [fallback] para no mostrar
/// detalles técnicos.
String userMessage(Object error, {String fallback = 'Algo salió mal. Revisa tu conexión e intenta de nuevo.'}) =>
    error is AppException ? error.message : fallback;
