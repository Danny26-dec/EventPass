import '../../../core/config/cloudinary_config.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';
import '../../media/data/cloudinary_uploader.dart';
import 'demo_events.dart';

/// Publica en Firestore los eventos de demostración a nombre del organizador
/// que inició sesión. Respeta las reglas de seguridad (se crean como cualquier
/// evento) y no duplica los que ya existen, así que se puede ejecutar de nuevo.
class DemoEventsSeeder {
  DemoEventsSeeder({required this._events, required this._uploader});

  final FirestoreEventRepository _events;
  final CloudinaryUploader _uploader;

  /// Devuelve cuántos eventos nuevos se crearon.
  Future<int> seed({required String organizerId, void Function(int done, int total)? onProgress}) async {
    final existing = (await _events.fetchOwned(organizerId)).map((event) => event.id).toSet();
    final pending = demoEvents().where((event) => !existing.contains(event.id)).toList();
    for (var i = 0; i < pending.length; i++) {
      final event = pending[i];
      await _events.create(event: _withImage(event, await _cloudinaryCopy(event.imageUrl)), organizerId: organizerId, publish: true);
      onProgress?.call(i + 1, pending.length);
    }
    return pending.length;
  }

  /// Copia la foto a Cloudinary. Si falla, se usa la dirección original para
  /// que el evento igual tenga imagen.
  Future<String> _cloudinaryCopy(String imageUrl) async {
    try {
      final copy = await _uploader.uploadFromUrl(
        source: Uri.parse(imageUrl),
        cloudName: CloudinaryConfig.cloudName,
        unsignedUploadPreset: CloudinaryConfig.uploadPreset,
        folder: CloudinaryConfig.folder,
      );
      return copy.toString();
    } catch (_) {
      return imageUrl;
    }
  }

  Event _withImage(Event event, String imageUrl) => Event(
        id: event.id,
        title: event.title,
        category: event.category,
        description: event.description,
        imageUrl: imageUrl,
        venue: event.venue,
        startsAt: event.startsAt,
        capacity: event.capacity,
        reservedCount: 0,
        latitude: event.latitude,
        longitude: event.longitude,
      );
}
