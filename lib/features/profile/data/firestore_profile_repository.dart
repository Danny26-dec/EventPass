import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/account_profile.dart';

class FirestoreProfileRepository {
  FirestoreProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Future<AccountProfile> fetch(User user) async {
    try {
      final profileDocument = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();
      if (!profileDocument.exists) {
        throw const AppException(
          'No encontramos tu perfil. Cierra sesión e inicia nuevamente.',
        );
      }
      final data = profileDocument.data()!;
      return AccountProfile(
        email: user.email ?? data['email'] as String? ?? '',
        role: data['role'] as String? ?? '',
        displayName: user.displayName ?? data['displayName'] as String?,
      );
    } on FirebaseException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    }
  }

  /// Devuelve `participant`, `organizer` o `null` si la cuenta no tiene perfil.
  Future<String?> roleOf(String userId) async {
    try {
      final profileDocument = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      return profileDocument.data()?['role'] as String?;
    } on FirebaseException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    }
  }

  String _messageFor(String code) => switch (code) {
    'permission-denied' => 'Firebase no permitió consultar o guardar estos datos. Revisa las reglas del proyecto.',
    'unavailable' => 'Firebase no está disponible. Comprueba tu conexión e inténtalo otra vez.',
    _ => 'No se pudo completar la operación en Firebase. Código: $code.',
  };
}
