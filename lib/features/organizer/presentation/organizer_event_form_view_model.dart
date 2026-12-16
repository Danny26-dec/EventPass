import 'package:flutter/foundation.dart';

import '../../../core/config/cloudinary_config.dart';
import '../../../core/errors/error_message.dart';
import '../../events/data/firestore_event_repository.dart';
import '../../events/domain/event.dart';
import '../../media/data/cloudinary_uploader.dart';

/// Los textos del formulario tal como los escribió el organizador.
class EventFormInput {
  const EventFormInput({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.venue,
    required this.capacity,
    required this.latitude,
    required this.longitude,
  });

  final String title;
  final String description;
  final String imageUrl;
  final String venue;
  final String capacity;
  final String latitude;
  final String longitude;
}

/// Estado del formulario para crear o editar un evento: carga el evento a
/// editar, sube la fotografía a Cloudinary, valida y guarda en Firestore.
class OrganizerEventFormViewModel extends ChangeNotifier {
  OrganizerEventFormViewModel({
    required this.eventId,
    required this.userId,
    required this._events,
    required this._roleOf,
    required this._newEventId,
    required this._createUploader,
  });

  static const categories = ['Música', 'Cine', 'Deportes'];

  /// `null` al crear un evento nuevo.
  final String? eventId;

  /// `null` cuando nadie inició sesión.
  final String? userId;
  final FirestoreEventRepository _events;
  final Future<String?> Function(String userId) _roleOf;
  final String Function() _newEventId;
  final CloudinaryUploader Function() _createUploader;

  String? role;
  Event? existing;
  bool isLoading = false;
  String? loadError;
  bool isSaving = false;
  bool isUploading = false;
  String category = 'Música';
  DateTime startsAt = DateTime.now().add(const Duration(days: 7));

  bool get needsLogin => userId == null;
  bool get isOrganizer => role == 'organizer';
  bool get isNew => eventId == null;
  bool get canUploadPhotos => CloudinaryConfig.isConfigured;

  Future<void> load() async {
    final userId = this.userId;
    if (userId == null) return;
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      role = await _roleOf(userId);
      final eventId = this.eventId;
      if (isOrganizer && eventId != null) {
        final event = await _events.fetchById(eventId);
        existing = event;
        category = event.category;
        startsAt = event.startsAt;
      }
    } catch (error) {
      loadError = userMessage(error, fallback: 'No se pudo cargar el evento.');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void selectCategory(String value) {
    category = value;
    notifyListeners();
  }

  void selectStartsAt(DateTime value) {
    startsAt = value;
    notifyListeners();
  }

  /// Sube la imagen a Cloudinary. Devuelve su URL HTTPS o el mensaje de error.
  Future<({String? url, String? error})> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    isUploading = true;
    notifyListeners();
    final uploader = _createUploader();
    try {
      final url = await uploader.upload(
        bytes: bytes,
        fileName: fileName,
        cloudName: CloudinaryConfig.cloudName,
        unsignedUploadPreset: CloudinaryConfig.uploadPreset,
        folder: CloudinaryConfig.folder,
      );
      return (url: url.toString(), error: null);
    } catch (error) {
      return (
        url: null,
        error: userMessage(error, fallback: 'No se pudo subir la fotografía.'),
      );
    } finally {
      uploader.close();
      isUploading = false;
      notifyListeners();
    }
  }

  /// Guarda el evento. Devuelve el mensaje de error, o `null` si se guardó.
  Future<String?> save(EventFormInput input) async {
    final userId = this.userId;
    if (userId == null) return 'Inicia sesión para guardar el evento.';
    final existing = this.existing;
    if ((existing == null || existing.startsAt != startsAt) &&
        !startsAt.isAfter(DateTime.now())) {
      return 'Elige una fecha y hora que todavía no hayan pasado.';
    }
    isSaving = true;
    notifyListeners();
    try {
      final latitude = input.latitude.trim();
      final longitude = input.longitude.trim();
      final event = Event(
        id: existing?.id ?? _newEventId(),
        title: input.title.trim(),
        category: category,
        description: input.description.trim(),
        imageUrl: input.imageUrl.trim(),
        venue: input.venue.trim(),
        startsAt: startsAt,
        capacity: int.parse(input.capacity.trim()),
        reservedCount: existing?.reservedCount ?? 0,
        status: existing?.status ?? 'draft',
        latitude: latitude.isEmpty ? null : double.parse(latitude),
        longitude: longitude.isEmpty ? null : double.parse(longitude),
      );
      if (existing == null) {
        await _events.create(event: event, organizerId: userId);
      } else {
        await _events.save(event);
      }
      return null;
    } catch (error) {
      return userMessage(
        error,
        fallback: 'No se pudo guardar el evento. Revisa tu conexión e intenta de nuevo.',
      );
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // Validaciones de cada campo: devuelven el mensaje de error o `null`.

  static String? requiredField(String? value) =>
      value == null || value.trim().isEmpty
      ? 'Este campo es obligatorio.'
      : null;

  static String? imageUrlError(String? value) =>
      value == null || Uri.tryParse(value.trim())?.scheme != 'https'
      ? 'Escribe una URL HTTPS válida.'
      : null;

  String? capacityError(String? value) {
    final capacity = int.tryParse(value?.trim() ?? '');
    if (capacity == null || capacity <= 0) {
      return 'Ingresa un número mayor que cero.';
    }
    final existing = this.existing;
    if (existing != null && capacity < existing.reservedCount) {
      return 'Ya hay ${existing.reservedCount} cupos reservados.';
    }
    return null;
  }

  static String? coordinateError(String? value, double min, double max) {
    if (value == null || value.trim().isEmpty) return null;
    final coordinate = double.tryParse(value.trim());
    return coordinate == null || coordinate < min || coordinate > max
        ? 'Valor entre $min y $max.'
        : null;
  }
}
