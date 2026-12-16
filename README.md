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
- Registro con selección obligatoria entre `participant` (Participante) y `organizer` (Organizador), inicio y cierre de sesión.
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

## Estado de Firebase real

La aplicación consulta los eventos publicados del proyecto `eventpass-238fe`. El catálogo y las categorías muestran los documentos que cumplen los filtros de publicación. La integración no crea cuentas ni eventos de prueba en producción.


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

## Ejecutar en Visual Studio Code

Instalar dependencias:

```powershell
flutter pub get
```

EventPass está conectado al proyecto Firebase `eventpass-238fe`. FlutterFire genera `lib/firebase_options.dart` y Android usa `android/app/google-services.json`; ambos archivos locales están ignorados por Git. La configuración predeterminada de fotografías usa la nube y el preset unsigned de EventPass, con la carpeta `eventpass/events`. Se puede sobrescribir con `--dart-define=CLOUDINARY_CLOUD_NAME=...`, `--dart-define=CLOUDINARY_UPLOAD_PRESET=...` y `--dart-define=CLOUDINARY_FOLDER=...`. No incluyas secretos.

En VS Code, abre **Run and Debug** y selecciona **EventPass (Chrome + Firebase)** para probar web o **EventPass (Android + Firebase)** para un emulador/dispositivo Android. Pulsa F5. El objetivo web y el APK Android se compilan correctamente.

La aplicación inicializa Firebase con la configuración local de EventPass. El catálogo consulta documentos publicados en Firestore y muestra el estado vacío o el error de consulta cuando corresponda. SQLite funciona en Android y web mediante el adaptador de cada plataforma.

Nunca guardar en Git credenciales administrativas, cuentas de servicio, tokens privados ni secretos de Cloudinary.

## Esquema inicial de Firestore

`events/{eventId}`: `title`, `category`, `description`, `imageUrl`, `venue`, `startsAt`, `capacity`, `reservedCount`, `latitude`, `longitude`, `organizerId` y `status` (`draft`, `published` o `cancelled`).

`events/{eventId}/reservations/{userId}`: `userId`, `eventId`, `status`, `reservedAt` y, al cancelar, `cancelledAt`. La reserva usa el UID como identificador para impedir duplicados.

El perfil `users/{userId}` se crea con el rol seleccionado durante el registro. Solo se admiten `participant` y `organizer`; las reglas impiden cambiar el rol después de crear el perfil. Al iniciar o crear una cuenta, Participante entra al catálogo y Organizador entra directamente a su panel. Crear eventos deja un borrador; el organizador lo publica desde **Mis eventos**. Solo los publicados aparecen en el catálogo.

Las reglas de `firestore.rules` se validan con Firebase Emulator Suite. El 15 de diciembre de 2026 se desplegaron exclusivamente en `eventpass-238fe` y se verificó que la versión publicada coincide con el archivo local. El catálogo consulta `status == published`; las reglas permiten esa consulta pública filtrada y restringen los borradores al organizador propietario.

## Verificaciones

```powershell
flutter analyze
flutter test
flutter build web --release
flutter build apk --debug
```

Pruebas de reglas y autenticación con emuladores locales:

```powershell
npm --prefix test/firestore_rules ci
firebase emulators:exec --only auth,firestore --project demo-eventpass "npm --prefix test/firestore_rules test"
```

## Trabajo restante

- Crear y publicar eventos desde la aplicación con una cuenta propia para validar el flujo real.
- Probar registro, inicio y reservas en producción con cuentas de QA designadas, sin usar datos de demostración.
- Revisar el preset unsigned `eventpass_upload` de EventPass. La prueba real de carga devolvió `Invalid extension in transformation: jpg,jpeg,png,webp`; revisar la transformación de entrada del preset y los formatos permitidos en la consola de Cloudinary.
- Validar el contrato final entre módulos antes de preparar la entrega definitiva.
