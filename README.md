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

En este avance:

- Proyecto Flutter Android y web con nombre interno `eventpass`.
- Tema oscuro morado y lima basado en el diseño aprobado; navegación de bienvenida, catálogo, detalle, inicio de sesión y registro en español.
- Modelo `Event`, manejo de errores, repositorio Firebase Auth y consulta/creación/publicación de eventos en Firestore.
- Registro con perfil inicial `participant`, inicio y cierre de sesión.
- Panel `organizer`: formularios validados para crear y editar, publicación y cancelación de eventos y consulta de participantes inscritos.
- Reserva y cancelación atómicas en Firestore: evita duplicados activos y comprueba cupos dentro de la transacción.
- Reglas iniciales de Firestore en `firestore.rules`.
- Contenido visual de muestra claramente rotulado. La autenticación y las reservas se habilitan solo tras conectar el proyecto Firebase de EventPass.

## Módulos de Romina Poma Matias (rama `romi`)

- **Mapa de eventos** (`/mapa`): `flutter_map` con OpenStreetMap, un marcador por evento con coordenadas y atribución visible. Tocar un marcador abre el detalle.
- **Favoritos con SQLite** (`/favoritos`): corazón en el detalle del evento; se guardan en `eventpass.db` con el `user_id`, así cada cuenta ve solo los suyos y se conservan al reiniciar la app.
- **Entradas digitales e historial** (`/mis-entradas`): al reservar o cancelar, la reserva de Firestore se copia a SQLite; cada entrada muestra un QR (`eventpass://ticket/<id>`) y su estado (vigente o cancelada). Firestore sigue siendo la fuente oficial al validar el acceso.
- **Fotografías con Cloudinary**: en el formulario del organizador, «Subir fotografía desde la galería» sube la imagen (JPG, PNG o WEBP, máximo 5 MB) con un preset sin firma y guarda la URL HTTPS en Firestore junto al evento. El nombre de la nube y el preset no son secretos; se pueden cambiar con `--dart-define=CLOUDINARY_CLOUD_NAME=...` y `--dart-define=CLOUDINARY_UPLOAD_PRESET=...`.
- **Validaciones, carga y errores**: los cupos no pueden quedar por debajo de los ya reservados, la fecha debe ser futura, los botones muestran indicadores de carga y los fallos de red o de permisos muestran mensajes claros con opción de reintentar.
- **Arquitectura MVVM**: cada pantalla (View) solo dibuja el estado de su ViewModel (`FavoritesViewModel`, `EventMapViewModel`, `MyTicketsViewModel`, con `ChangeNotifier` y `ListenableBuilder`), y el ViewModel usa los repositorios de la capa `data` (SQLite, Firestore, Cloudinary).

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
- Completar la integración y validación de los módulos de mapa, fotografías, favoritos e historial.
- Validar el contrato final entre módulos antes de preparar la entrega definitiva.
