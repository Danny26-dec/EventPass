# EventPass

Aplicación móvil en Flutter para descubrir eventos, consultar su información y reservar entradas gratuitas con cupos limitados.

## Equipo y seguimiento

- Eva Daniela Flores Arroyo
- Romina Poma Matias
- [Tablero del proyecto en Trello](https://trello.com/b/I6YiRc9H/eventpass-proyecto-integrador-flutter)

## Tecnologías y arquitectura

- Flutter y Dart
- MVVM por funcionalidad, con repositorios y adaptadores de datos
- `go_router` para navegación
- Firebase Authentication y Cloud Firestore
- SQLite con `sqflite`
- OpenStreetMap con `flutter_map`
- Subida de imágenes a Cloudinary mediante su API HTTPS
- Operaciones de red con `async`/`await`

## Estado del primer avance

Implementado en `feature/daniela`:

- Proyecto Flutter Android y web con nombre interno `eventpass`.
- Tema oscuro morado y lima basado en el diseño aprobado; navegación de bienvenida, catálogo, detalle, inicio de sesión y registro en español.
- Modelo `Event`, manejo de errores, repositorio Firebase Auth y consulta/creación/publicación de eventos en Firestore.
- Registro con perfil inicial `participant`, inicio y cierre de sesión.
- Panel `organizer`: formularios validados para crear y editar, publicación y cancelación de eventos y consulta de participantes inscritos.
- Reserva y cancelación atómicas en Firestore: evita duplicados activos y comprueba cupos dentro de la transacción.
- Reglas iniciales de Firestore en `firestore.rules`.
- Contenido visual de muestra claramente rotulado. La autenticación y las reservas se habilitan solo tras conectar el proyecto Firebase de EventPass.

Los módulos de mapa OpenStreetMap, carga Cloudinary, SQLite para favoritos e historial y sincronización de entradas están preparados en `EventPass_Romina.zip`, junto con pruebas e instrucciones de integración. La rama de Romina se mantiene separada para que ella la revise y publique desde su propia cuenta.

## Requisitos locales

- Flutter SDK estable y Dart incluidos en Flutter
- Android SDK y un emulador o dispositivo Android para ejecutar la app móvil
- Git

Comprobar el entorno:

```powershell
flutter --version
dart --version
git --version
flutter doctor -v
flutter devices
```

## Ejecutar

Instalar dependencias:

```powershell
flutter pub get
```

Sin Firebase, la bienvenida y el catálogo muestran datos de ejemplo; no permiten reservar ni crear una cuenta.

Para conectar Firebase:

1. Crear un proyecto Firebase exclusivo para EventPass.
2. Registrar las aplicaciones Android (paquete `edu.eventpass.eventpass`) y web si se usa esa plataforma.
3. Activar Email/Password en Firebase Authentication, crear Firestore y publicar las reglas revisadas de `firestore.rules`.
4. Crear un archivo local `firebase.local.json` (está ignorado por Git) con las claves `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID` y, si aplica, `FIREBASE_STORAGE_BUCKET`.
5. Iniciar la app con:

```powershell
flutter run --dart-define-from-file=firebase.local.json
```

`FIREBASE_API_KEY` es la clave de cliente de Firebase y no reemplaza reglas de seguridad. Nunca guardar en Git credenciales administrativas, cuentas de servicio, tokens privados ni secretos de Cloudinary.

## Esquema inicial de Firestore

`events/{eventId}`: `title`, `category`, `description`, `imageUrl`, `venue`, `startsAt`, `capacity`, `reservedCount`, `latitude`, `longitude`, `organizerId` y `status` (`draft`, `published` o `cancelled`).

`events/{eventId}/reservations/{userId}`: `userId`, `eventId`, `status`, `reservedAt` y, al cancelar, `cancelledAt`. La reserva usa el UID como identificador para impedir duplicados.

Antes de publicar, validar las reglas con el emulador de Firebase y completar cualquier índice que Firestore solicite en el proyecto real.

## Verificaciones

```powershell
flutter analyze
flutter test
flutter build web --release
```

## Trabajo restante

- Ejecutar y revisar la app en emulador/dispositivo, incluidos flujos conectados a Firebase.
- Proteger las rutas de organizador por rol y probar formularios con un proyecto Firebase propio.
- Probar reglas y reservas concurrentes con Firebase Emulator Suite.
- Integrar y revisar el ZIP de Romina en su workspace; Romina deberá realizar sus propias comprobaciones y commits desde su cuenta en `feature/romina`.
- Validar el contrato final entre módulos antes de preparar la entrega definitiva.

No se ha publicado ningún cambio en `main` ni en GitHub.
