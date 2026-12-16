# EventPass

**Versión 1.0.0 · Android y web**

EventPass permite descubrir eventos locales y reservar entradas gratuitas con cupos limitados. Reúne en una misma aplicación la publicación de eventos, la gestión de inscripciones y la revisión administrativa.

[Repositorio en GitHub](https://github.com/Danny26-dec/EventPass) · [Tablero en Trello](https://trello.com/b/I6YiRc9H/eventpass-proyecto-integrador-flutter)

## Roles

| Rol | Funcionalidades |
| --- | --- |
| **Participante** | Explorar, buscar y filtrar eventos publicados, consultar detalles y ubicaciones, guardar favoritos, reservar o cancelar entradas gratuitas y consultar el historial y el QR de sus entradas. |
| **Organizador** | Crear, editar, publicar y cancelar eventos propios, definir fecha, lugar, categoría, fotografía y cupos, y consultar las inscripciones. |
| **Administrador** | Consultar estadísticas, gestionar usuarios, moderar eventos, consultar reservas, administrar permisos y acceder a su cuenta. |

El catálogo publicado se puede explorar como visitante. Para reservar se necesita una cuenta de Participante. Las reservas y los cupos se actualizan mediante una transacción de Firestore.

## Administración

| Módulo | Operaciones |
| --- | --- |
| **Inicio** | Estadísticas de perfiles, participantes, organizadores, administradores, eventos y reservas, consultadas en Firestore. |
| **Usuarios** | Listar, buscar, filtrar, abrir perfiles y bloquear o desbloquear el acceso a las operaciones protegidas de EventPass. |
| **Eventos** | Listar, buscar, filtrar, consultar detalles, retirar un evento, devolverlo a borrador o eliminarlo lógicamente. Las reservas permanecen en Firestore. |
| **Reservas** | Listar, buscar por identificador de evento o participante, filtrar por estado y consultar los detalles. |
| **Administradores** | Asignar y retirar permisos, restaurar el rol previo y consultar la actividad administrativa. Una transacción protege al último administrador incluso ante cambios simultáneos. |
| **Mi cuenta** | Consultar el perfil y cerrar sesión. |

El registro público permite elegir Participante u Organizador. Las reglas de Firestore verifican los permisos, el estado de bloqueo y el registro de auditoría de las operaciones administrativas. El bloqueo se aplica en EventPass y conserva el registro de la cuenta en Firebase Authentication.

## Capturas

| Bienvenida en Chrome | Catálogo en Chrome |
| --- | --- |
| ![Pantalla de bienvenida de EventPass](docs/capturas/bienvenida.png) | ![Catálogo de EventPass con buscador, categorías y estado sin eventos](docs/capturas/catalogo.png) |

Capturas reales del avance `v0.7.0`, correspondientes a las pantallas públicas conservadas en esta versión.

## Equipo y aportes

| Integrante | Aportes |
| --- | --- |
| **Eva Daniela Flores Arroyo** | Base Flutter, tema y navegación, autenticación y roles, catálogo y filtros, gestión de eventos, reservas con control de cupos, reglas de Firestore y panel administrativo. |
| **Romina Poma Matias** | Mapa y marcadores, carga de fotografías, favoritos con SQLite, historial y entradas QR, y refactorización de pantallas con ViewModels. |

## Tecnologías y arquitectura

| Tecnología | Uso |
| --- | --- |
| Flutter y Dart | Interfaz en español para Android y web. |
| `go_router` | Navegación y protección de rutas por rol. |
| Firebase Authentication | Registro e inicio de sesión con correo y contraseña. |
| Cloud Firestore | Perfiles, eventos, reservas, contador de administradores y auditoría. |
| Cloudinary | Carga y entrega HTTPS de fotografías de eventos. |
| SQLite | Favoritos e historial local por usuario, con adaptador para web. |
| OpenStreetMap y `flutter_map` | Mapa y marcadores para los eventos con coordenadas. |
| `qr_flutter` | Representación del identificador de cada entrada como QR. |

La arquitectura **MVVM** organiza el código por funcionalidad. Las vistas presentan el estado de sus ViewModels y los repositorios conectan la aplicación con Firebase, SQLite y Cloudinary.

```text
lib/
  app/                Rutas y configuración de la aplicación
  core/               Tema, sesión y componentes compartidos
  features/
    admin/            Panel, estadísticas y auditoría
    auth/             Registro e inicio de sesión
    events/           Catálogo y detalle
    organizer/        Eventos propios e inscripciones
    profile/          Cuenta y sesión
    favorites/        Favoritos y almacenamiento local
    reservations/     Reservas y cupos
    tickets/          Historial y QR
    map/              Mapa y marcadores
    media/            Fotografías
    welcome/          Bienvenida
firestore.rules       Reglas de acceso
test/                 Pruebas de Flutter y Firestore
```

Los documentos principales son `users/{uid}`, `events/{id}` y `events/{id}/reservations/{uid}`. Los cambios de permisos quedan vinculados al contador en `adminConfig/access` y a su registro en `adminAudit`.

## Instalación y ejecución

### Requisitos

- Git y Flutter estable con una versión de Dart compatible con `^3.13.7`.
- Chrome para web o Android SDK y un emulador o dispositivo para Android.
- Firebase CLI y FlutterFire CLI para generar la configuración del cliente.
- Acceso a un proyecto Firebase con Authentication de correo y contraseña y Cloud Firestore.

```sh
git clone https://github.com/Danny26-dec/EventPass.git
cd EventPass
git checkout v1.0.0
flutter doctor
flutter pub get
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=eventpass-238fe --platforms=android,web
flutter run -d chrome
```

Usa `eventpass-238fe` si tienes autorización sobre el proyecto del equipo. Para un entorno propio, sustituye el identificador y publica [las reglas](firestore.rules) en ese entorno. La configuración genera `lib/firebase_options.dart` y, para Android, `android/app/google-services.json`. Estos archivos se mantienen fuera de Git. En Android, usa `flutter devices` y `flutter run -d ID_DEL_DISPOSITIVO`.

La aplicación usa la configuración de Cloudinary de EventPass. Para un entorno propio pasa `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET` y `CLOUDINARY_FOLDER` mediante `--dart-define`, con un preset sin firma del entorno correspondiente. Conserva fuera del cliente las claves secretas y las credenciales administrativas.

## Primer administrador en Firebase

Realiza este proceso una sola vez desde una cuenta con permiso de edición en Firebase Console. Las reglas de esta versión ya se desplegaron en `eventpass-238fe`. La creación de la primera cuenta administrativa y la validación de los tres roles con sesiones reales siguen pendientes.

1. En **Authentication → Users**, localiza una cuenta real y activa que controles, preferiblemente con rol Participante. Si necesitas una nueva, regístrala en EventPass como Participante. Copia el UID de la cuenta en la consola.
2. En **Firestore → Data**, selecciona la base `(default)`. Comprueba que ningún perfil tiene `role = admin` y que `adminConfig/access` aún no existe. Si ya existe alguno, revisa el estado con el equipo antes de continuar.
3. Crea el documento `adminConfig/access` y añade `count` de tipo número con valor entero `1`.
4. Abre `users/{UID}`. Añade `previousRole` de tipo texto con el rol actual de la cuenta (`participant` u `organizer`) y cambia `role` a `admin`. Conserva el resto del perfil.
5. Inicia sesión con esa cuenta en EventPass. Verifica que se abre el panel y el contador **Administradores** muestra `1`. Registra internamente la activación inicial. Usa el módulo **Administradores** para los cambios posteriores.

## Verificación y estado

| Comprobación | Resultado observado |
| --- | --- |
| Flutter | **35 de 35 pruebas aprobadas** en la rama administrativa antes de integrar los últimos commits de `main`. Cubren navegación, formularios, filtros, favoritos y entradas. |
| Firebase Emulator Suite | **12 de 12 pruebas aprobadas**, incluidas 5 administrativas. Cubren permisos y auditoría, asignación y retiro de roles, revocaciones simultáneas, bloqueo y conservación de reservas tras la eliminación lógica. |
| Chrome y Firebase | Panel administrativo abierto y consultado con emuladores. Después del despliegue en producción se confirmó que el catálogo público seguía devolviendo el evento publicado y que los recuentos de datos existentes se conservaron. |
| Cloudinary | Carga y recuperación de archivos PNG y JPEG comprobadas con HTTP 200 en el entorno de EventPass. |

Para reproducir las verificaciones en un entorno local:

```sh
flutter test
npm --prefix test/firestore_rules ci
firebase emulators:exec --only auth,firestore --project demo-eventpass "npm --prefix test/firestore_rules test"
```

Para revisar el panel con datos desechables, inicia Auth y Firestore Emulator con el proyecto `demo-eventpass`, ejecuta `node test/firestore_rules/seed_admin_preview.mjs` y usa el acceso temporal que imprime el script. Inicia Flutter con `--dart-define=EVENTPASS_LOCAL_FIREBASE=true --dart-define=CLOUDINARY_CLOUD_NAME= --dart-define=CLOUDINARY_UPLOAD_PRESET=`. Los emuladores requieren Firebase CLI y JDK 21.
