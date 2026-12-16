# EventPass

**Avance del 70 % · v0.7.0 · Android y web**

EventPass permite descubrir eventos locales, consultar dónde se realizan y reservar entradas gratuitas con cupos limitados. Los organizadores pueden publicar sus actividades y llevar el control de las inscripciones desde la misma aplicación.

[Repositorio en GitHub](https://github.com/Danny26-dec/EventPass) · [Tablero en Trello](https://trello.com/b/I6YiRc9H/eventpass-proyecto-integrador-flutter)

## Funcionalidades

| Rol | Qué puede hacer |
| --- | --- |
| Participante | Buscar y filtrar eventos publicados, consultar el detalle y su ubicación, guardar favoritos, reservar o cancelar una entrada gratuita y ver el historial de entradas con QR. |
| Organizador | Crear y editar borradores, publicar o cancelar sus eventos, definir categoría, día, hora, lugar, fotografía y cupos, y consultar las inscripciones de sus propios eventos. |

El catálogo se puede explorar sin iniciar sesión. La reserva requiere una cuenta de Participante. Firestore actualiza la reserva y el cupo en una misma transacción para impedir duplicados activos y sobrecupos.

## Capturas de la aplicación

| Bienvenida en web | Catálogo en web |
| --- | --- |
| ![Pantalla de bienvenida de EventPass](docs/capturas/bienvenida.png) | ![Catálogo de EventPass con buscador, categorías y estado sin eventos](docs/capturas/catalogo.png) |

Las capturas se tomaron durante la ejecución de la aplicación. El catálogo muestra el estado que corresponde cuando una categoría todavía no tiene eventos publicados.

## Equipo y aportes

| Integrante | Responsabilidades en el avance |
| --- | --- |
| **Eva Daniela Flores Arroyo** | Base Flutter, tema y navegación. Autenticación, selección de rol, catálogo y filtros, gestión de eventos, reservas con control de cupos y reglas de Firestore. |
| **Romina Poma Matias** | Mapa y marcadores, carga de fotografías, favoritos con SQLite, historial y entradas QR. ViewModels de mapa, favoritos y entradas, con sus pruebas. |

## Tecnologías y datos

| Tecnología o servicio | Uso |
| --- | --- |
| Flutter y Dart | Interfaz en español para Android y web, con operaciones asíncronas. |
| `go_router` | Navegación entre bienvenida, catálogo, perfil y panel del Organizador. |
| Firebase Authentication | Registro e inicio de sesión con correo y contraseña. |
| Cloud Firestore | Perfiles y roles, eventos, reservas y cupos. Las reglas controlan quién puede consultar y modificar estos datos. |
| Cloudinary | Carga y entrega HTTPS de fotografías. Firestore almacena la URL asociada al evento. |
| SQLite | Favoritos por usuario y copia local del historial de entradas. En web usa el adaptador SQLite para navegador. |
| OpenStreetMap y `flutter_map` | Mapa con atribución y marcadores para eventos con coordenadas. |
| `qr_flutter` | Representación del identificador de la entrada como código QR. |

## Arquitectura

EventPass organiza el código por funcionalidad y usa **MVVM**. Las vistas presentan el estado de los ViewModels donde corresponde. Los repositorios y servicios concentran el acceso a Firebase, SQLite y Cloudinary.

```text
lib/
  main.dart               Inicio de Flutter y Firebase
  app/                    Rutas y configuración de la aplicación
  core/                   Tema, sesión y componentes compartidos
  features/
    auth/                 Autenticación y elección de rol
    events/               Catálogo y detalle
    organizer/            Gestión de eventos e inscritos
    profile/              Cuenta y sesión
    favorites/            Favoritos y base SQLite
    tickets/              Reservas, historial y QR
    map/                  Mapa y marcadores
    media/                Carga de fotografías
    welcome/              Pantalla de bienvenida
firestore.rules           Permisos de Firestore
test/                     Pruebas Flutter y de reglas
```

Firestore organiza los datos en `users/{uid}`, `events/{id}` y `events/{id}/reservations/{uid}`. La consulta pública del catálogo incluye los eventos publicados. El Organizador administra sus propios eventos y el Participante gestiona su propia reserva.

## Instalación y ejecución

### Requisitos

- Git y Flutter estable con Dart compatible con el rango `^3.13.7` de `pubspec.yaml`.
- Chrome para web. Para Android, Android SDK y un emulador o dispositivo conectado.
- Firebase CLI y FlutterFire CLI para generar la configuración si aún no está disponible.
- Acceso al proyecto Firebase del equipo, o un proyecto propio con Authentication de correo y contraseña y Cloud Firestore habilitados.

### Preparación

```sh
git clone https://github.com/Danny26-dec/EventPass.git
cd EventPass
git checkout v0.7.0
flutter pub get
flutter doctor
```

Para generar los archivos locales del cliente con acceso al proyecto del equipo:

```sh
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=eventpass-238fe --platforms=android,web
```

Para un proyecto propio, sustituye el ID y aplica el archivo [firestore.rules](firestore.rules) a ese proyecto. Verifica que exista `lib/firebase_options.dart` y, para Android, `android/app/google-services.json`. Ambos se generan para cada entorno y se mantienen fuera de Git. La carga usa el preset sin firma de EventPass. Con una cuenta propia de Cloudinary, configura sus valores con `--dart-define=CLOUDINARY_CLOUD_NAME=...`, `--dart-define=CLOUDINARY_UPLOAD_PRESET=...` y `--dart-define=CLOUDINARY_FOLDER=...`.

### Arranque

```sh
flutter run -d chrome
```

Para Android, inicia el emulador o conecta el dispositivo, ejecuta `flutter devices` y usa `flutter run -d ID_DEL_DISPOSITIVO`. Estos comandos también se pueden ejecutar desde la terminal integrada de Visual Studio Code.

## Pruebas y resultados

| Comprobación | Resultado observado |
| --- | --- |
| Flutter | 29 pruebas aprobadas en la integración inicial. Los casos incluyen navegación, formularios, roles, categorías y entradas QR. |
| ViewModels de mapa, favoritos y entradas | 6 pruebas nuevas aprobadas tras incorporar la actualización de Romina. |
| Firebase Emulator Suite | 7 pruebas aprobadas de autenticación y reglas, con casos de publicación, permisos por rol, cancelación y límites de cupo. |
| Chrome y Android | Se abrió la pantalla inicial en Chrome y la app arrancó en un emulador Pixel 8. En Chrome se observó una lectura real del catálogo publicado y la carga del mapa. |
| Cloudinary | Las cargas reales de PNG y JPEG devolvieron HTTP 200. Las imágenes quedaron en `eventpass/events` y las dos URLs devolvieron HTTP 200 con el tipo esperado. |

```sh
flutter test
npm --prefix test/firestore_rules ci
firebase emulators:exec --only auth,firestore --project demo-eventpass "npm --prefix test/firestore_rules test"
```

El avance del **70 %** incluye los recorridos de Participante y Organizador. El alcance de esta etiqueta corresponde a esos dos roles.
