import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    }
  }

  @override
  Future<void> register({required String email, required String password}) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final user = credential.user;
      if (user == null) throw const AppException('Firebase no devolvió la cuenta creada.');
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'role': 'participant',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    } on FirebaseException catch (error) {
      throw AppException('La cuenta se creó, pero no pudimos guardar el perfil. Vuelve a iniciar sesión.', cause: error);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _messageFor(String code) => switch (code) {
        'invalid-email' => 'El correo no tiene un formato válido.',
        'user-not-found' || 'invalid-credential' => 'No se pudo validar el correo o la contraseña.',
        'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
        'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
        'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
        _ => 'No se pudo completar la solicitud. Inténtalo nuevamente.',
      };
}
