import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/event.dart';

/// Firestore adapter for the event catalog and organizer operations.
class FirestoreEventRepository {
  FirestoreEventRepository(this._firestore);

  final FirebaseFirestore _firestore;
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');

  Future<List<Event>> fetchPublished() async {
    try {
      final snapshot = await _events
          .where('status', isEqualTo: 'published')
          .get();
      return snapshot.docs
          .map((document) => Event.fromMap(document.id, document.data()))
          .toList();
    } on FirebaseException catch (error) {
      throw AppException(_catalogError(error), cause: error);
    }
  }

  Future<void> save(Event event) async {
    try {
      await _events.doc(event.id).update({
        'title': event.title,
        'category': event.category,
        'description': event.description,
        'imageUrl': event.imageUrl,
        'venue': event.venue,
        'startsAt': event.startsAt.toIso8601String(),
        'capacity': event.capacity,
        'latitude': event.latitude,
        'longitude': event.longitude,
      });
    } on FirebaseException catch (error) {
      throw AppException('No se pudo guardar el evento.', cause: error);
    }
  }

  Future<List<Event>> fetchOwned(String organizerId) async {
    try {
      final snapshot = await _events
          .where('organizerId', isEqualTo: organizerId)
          .get();
      return snapshot.docs
          .map((document) => Event.fromMap(document.id, document.data()))
          .toList();
    } on FirebaseException catch (error) {
      throw AppException('No se pudieron cargar tus eventos.', cause: error);
    }
  }

  Future<void> create({
    required Event event,
    required String organizerId,
    bool publish = false,
  }) async {
    try {
      await _events.doc(event.id).set({
        ...event.toMap(),
        'organizerId': organizerId,
        'status': publish ? 'published' : 'draft',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw AppException('No se pudo crear el evento.', cause: error);
    }
  }

  Future<void> setPublished({
    required String eventId,
    required bool published,
  }) async {
    try {
      await _events.doc(eventId).update({
        'status': published ? 'published' : 'draft',
      });
    } on FirebaseException catch (error) {
      throw AppException(
        'No se pudo cambiar la publicación del evento.',
        cause: error,
      );
    }
  }

  Future<void> cancelEvent(String eventId) async {
    try {
      await _events.doc(eventId).update({'status': 'cancelled'});
    } on FirebaseException catch (error) {
      throw AppException('No se pudo cancelar el evento.', cause: error);
    }
  }

  Future<void> deleteDraftOrEmptyEvent(String eventId) async {
    try {
      await _events.doc(eventId).delete();
    } on FirebaseException catch (error) {
      throw AppException('No se pudo eliminar el evento.', cause: error);
    }
  }

  Future<List<Map<String, dynamic>>> fetchParticipants(String eventId) async {
    try {
      final snapshot = await _events
          .doc(eventId)
          .collection('reservations')
          .where('status', isEqualTo: 'reserved')
          .get();
      return snapshot.docs
          .map((document) => {'id': document.id, ...document.data()})
          .toList();
    } on FirebaseException catch (error) {
      throw AppException(
        'No se pudieron consultar las reservas.',
        cause: error,
      );
    }
  }

  Future<Event> fetchById(String id) async {
    try {
      final document = await _events.doc(id).get();
      if (!document.exists || document.data() == null) {
        throw const AppException('Este evento ya no está disponible.');
      }
      return Event.fromMap(document.id, document.data()!);
    } on FirebaseException catch (error) {
      throw AppException('No se pudo cargar el evento.', cause: error);
    }
  }

  String _catalogError(FirebaseException error) => switch (error.code) {
    'permission-denied' => 'Firebase denegó la lectura del catálogo. Revisa las reglas de Firestore para eventos publicados.',
    'unavailable' => 'No se pudo conectar con Firestore. Comprueba la conexión e inténtalo otra vez.',
    'failed-precondition' =>
      'Firestore requiere una configuración adicional para esta consulta: ${error.message ?? error.code}.',
    _ =>
      'No se pudo consultar Firestore (${error.code}): ${error.message ?? 'error sin detalle'}.',
  };
}
