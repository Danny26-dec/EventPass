# EventPass

**Versión 1.0.1 · Android y web**

EventPass permite descubrir eventos locales y reservar entradas gratuitas con cupos limitados. Reúne en una misma aplicación la publicación de eventos, la gestión de inscripciones y la revisión administrativa.

[Abrir EventPass en la web](https://eventpass-238fe.web.app/) · [Repositorio en GitHub](https://github.com/Danny26-dec/EventPass) · [Tablero en Trello](https://trello.com/b/I6YiRc9H/eventpass-proyecto-integrador-flutter)

## Roles

| Rol | Funcionalidades |
| --- | --- |
| **Participante** | Explorar, buscar y filtrar eventos publicados, consultar detalles, abrir el mapa y copiar los datos de un evento para compartirlos, guardar favoritos, reservar o cancelar entradas gratuitas, filtrar el historial por estado y mostrar el QR de las entradas activas. |
| **Organizador** | Crear, editar, publicar y cancelar eventos propios, definir fecha, lugar, categoría, fotografía y cupos, seleccionar una ubicación en el mapa y consultar las inscripciones. El panel muestra estadísticas, permite buscar y filtrar eventos propios, duplicarlos como borrador y eliminar borradores sin reservas. |
| **Administrador** | Consultar estadísticas, gestionar usuarios, moderar eventos, consultar reservas, administrar permisos y acceder a su cuenta. |

El catálogo publicado se puede explorar como visitante. Para reservar se necesita una cuenta de Participante. Las reservas y los cupos se actualizan mediante una transacción de Firestore. En **Mi cuenta → Cambiar de rol**, una cuenta personal puede alternar entre Participante y Organizador y conservar su UID, sus datos y su último rol.

## Administración

| Módulo | Operaciones |
| --- | --- |
| **Inicio** | Estadísticas de perfiles, participantes, organizadores, administradores, eventos y reservas, consultadas en Firestore. |
| **Usuarios** | Listar, buscar, filtrar, abrir perfiles y bloquear o desbloquear el acceso a las operaciones protegidas de EventPass. |
| **Eventos** | Listar, buscar, filtrar, consultar detalles, retirar un evento, devolverlo a borrador o eliminarlo lógicamente. Las reservas permanecen en Firestore. |
| **Reservas** | Listar, buscar por identificador de evento o participante, filtrar por estado y consultar los detalles. |
| **Administradores** | Consultar la jerarquía y la auditoría. Las cuentas autorizadas pueden asignar y retirar permisos mediante una transacción que protege el contador y al último administrador. |
| **Mi cuenta** | Consultar el perfil y cerrar sesión. |

El registro público permite elegir Participante u Organizador. El permiso `adminLevel` se guarda aparte del rol personal y la cuenta que lo posee solo puede entrar a **Administración** y **Mi cuenta**. Al retirarlo, vuelve al último rol personal con el mismo UID. El bloqueo se aplica en EventPass y conserva el registro de Firebase Authentication.

| Autoridad | Alcance |
| --- | --- |
| **Propietaria principal (Daniela)** | Gestiona el sistema, concede y retira permisos de administradores normales y gestiona la autoridad principal de Romina. Su UID queda protegido frente a cambios desde la aplicación. |
| **Administradora principal (Romina)** | Gestiona usuarios, eventos y reservas, y concede o retira permisos de administradores normales. Su UID queda protegido frente a administradores normales. |
| **Administrador normal** | Consulta estadísticas y reservas y gestiona cuentas personales y eventos. Las acciones de asignar permisos solo están disponibles para las autoridades anteriores. |

Antes de conceder permisos, el panel indica cuántos eventos y reservas están vinculados a la cuenta. Quien autoriza confirma que el correo se dedica a administración y es independiente del personal. Firestore exige que esa confirmación quede en la auditoría. La aplicación puede proteger los datos por UID pero Firebase no identifica si dos direcciones pertenecen a la misma persona. Las cuentas actuales de Daniela y Romina se conservan por sus UID verificados.

## Capturas

| Bienvenida en Chrome | Catálogo en Chrome |
| --- | --- |
| ![Pantalla de bienvenida de EventPass](docs/capturas/bienvenida.png) | ![Catálogo de EventPass con buscador, categorías y estado sin eventos](docs/capturas/catalogo.png) |

Capturas reales del avance `v0.7.0`, correspondientes a las pantallas públicas conservadas en esta versión.

## Equipo y aportes

| Integrante | Aportes |
| --- | --- |
| **Eva Daniela Flores Arroyo** | Base Flutter, tema y navegación, autenticación y roles, catálogo y filtros, gestión de eventos, reservas con control de cupos, reglas de Firestore y panel administrativo. |
| **Romina Poma Matias** | Mapa y marcadores, carga de fotografías, favoritos con SQLite, historial y entradas QR, refactorización de pantallas con ViewModels y mejoras en los paneles de Organizador y Participante, incluidos el selector de ubicación y los filtros de entradas. |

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
git checkout v1.0.1
flutter doctor
flutter pub get
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=eventpass-238fe --platforms=android,web
flutter run -d chrome
```

Usa `eventpass-238fe` si tienes autorización sobre el proyecto del equipo. Para un entorno propio, sustituye el identificador y publica [las reglas](firestore.rules) en ese entorno. La configuración genera `lib/firebase_options.dart` y, para Android, `android/app/google-services.json`. Estos archivos se mantienen fuera de Git. En Android, usa `flutter devices` y `flutter run -d ID_DEL_DISPOSITIVO`.

La aplicación usa la configuración de Cloudinary de EventPass. Para un entorno propio pasa `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET` y `CLOUDINARY_FOLDER` mediante `--dart-define`, con un preset sin firma del entorno correspondiente. Conserva fuera del cliente las claves secretas y las credenciales administrativas.

## Migración de las cuentas administrativas existentes

Las reglas de la jerarquía administrativa y la migración de los perfiles existentes ya se aplicaron en `eventpass-238fe`. Daniela y Romina conservaron sus UID y sus niveles de autoridad. El procedimiento siguiente sirve para preparar una migración equivalente en otro entorno autorizado con cuentas administrativas existentes. El script [prepare_admin_migration.mjs](scripts/prepare_admin_migration.mjs) verifica que los UID indicados correspondan a administradores activos en Authentication y Firestore, que el contador coincida y que no haya una migración previa. Por defecto solo lee y muestra el resumen.

1. Desde una sesión autorizada de Google Cloud obtén un token OAuth de corta duración con acceso administrativo a Authentication y Firestore. Colócalo en `EVENTPASS_MIGRATION_TOKEN` en la terminal, sin guardarlo en el repositorio ni escribirlo en el historial. Pasa los UID comprobados en Firebase Authentication.
2. Ejecuta `node scripts/prepare_admin_migration.mjs --owner-uid UID_DANIELA --lead-uid UID_ROMINA`. Revisa que se conservan ambas cuentas y respalda las reglas activas, los perfiles administrativos y el documento `adminConfig/access` por un medio privado.
3. Después de la autorización, publica las reglas y ejecuta el mismo comando con `--apply` inmediatamente. Durante el intervalo puede quedar temporalmente inhabilitado el panel administrativo. El cambio escribe juntos el contador, los UID protegidos y la autoridad de cada perfil. Si cambió un documento desde su lectura, el lote se rechaza completo. Conserva los perfiles, las cuentas, los eventos, las reservas, la auditoría previa y los datos locales.
4. Comprueba los tres roles en producción. Si no se pudo completar el lote tras publicar las reglas, recupera primero las reglas activas respaldadas y revisa el motivo del fallo antes de reintentar.

Los usuarios con permisos IAM de Editor o Propietario que les permitan escribir en Firestore pueden cambiar datos desde la consola o un SDK de servidor al margen de las reglas del cliente. Mantén bajo control esos accesos. Esta revisión conserva las asignaciones IAM y el plan actual.

## Verificación y estado

| Comprobación | Resultado observado |
| --- | --- |
| Flutter | `flutter analyze` sin incidencias y **51 pruebas aprobadas**. Incluyen navegación, formularios, favoritos, historial y QR, filtros y estadísticas del organizador, duplicación como borrador y protección de borradores con reservas. |
| Firebase Emulator Suite | **15 pruebas aprobadas** en un entorno aislado. Incluyen cambios de rol con conservación de datos, permisos directos, protección de cuentas y revocaciones simultáneas. |
| Firebase real | Reglas desplegadas y jerarquía de Daniela y Romina verificada en los datos de producción. En Chrome, una sesión administrativa existente cargó el panel y sus estadísticas. Queda pendiente la verificación autenticada de Participante y Organizador con cuentas reales. |
| Cloudinary | Carga y recuperación de archivos PNG y JPEG comprobadas con HTTP 200 en la verificación anterior de EventPass. |
| Chrome con Firebase Emulator Suite | Inicio de sesión con los tres roles. Se comprobaron las métricas del Organizador, el selector de OpenStreetMap y el guardado de coordenadas, la consulta del evento y su marcador como Participante, y la visualización de los niveles de autoridad en Administración. |
| Android | APK de compilación `1.0.1+3` instalado e iniciado en un emulador Pixel 8. La configuración actual usa la firma de depuración para la instalación directa. |

Para reproducir las verificaciones en un entorno local:

```sh
flutter test
npm --prefix test/firestore_rules ci
firebase emulators:exec --only auth,firestore --project demo-eventpass "npm --prefix test/firestore_rules test"
```

Para revisar el panel con datos desechables, inicia Auth y Firestore Emulator con el proyecto `demo-eventpass`, ejecuta `node test/firestore_rules/seed_admin_preview.mjs` y usa el acceso temporal que imprime el script. Inicia Flutter con `--dart-define=EVENTPASS_LOCAL_FIREBASE=true --dart-define=CLOUDINARY_CLOUD_NAME= --dart-define=CLOUDINARY_UPLOAD_PRESET=`. Los emuladores requieren Firebase CLI y JDK 21.
