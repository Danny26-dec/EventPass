import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/session/account_role.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppException('Firebase no devolvió la cuenta iniciada.');
      }
      return await _roleFor(user.uid);
    } on FirebaseAuthException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    }
  }

  @override
  Future<String> register({
    required String email,
    required String password,
    required String role,
  }) async {
    if (!_validRoles.contains(role)) {
      throw const AppException('Selecciona Participante u Organizador.');
    }
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AppException('Firebase no devolvió la cuenta creada.');
      }
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'email': user.email,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return role;
    } on FirebaseAuthException catch (error) {
      throw AppException(_messageFor(error.code), cause: error);
    } on FirebaseException catch (error) {
      await _auth.signOut();
      throw AppException(
        'La cuenta se creó, pero no pudimos guardar el perfil. Vuelve a iniciar sesión.',
        cause: error,
      );
    }
  }

  static const _validRoles = {'participant', 'organizer'};

  Future<String> _roleFor(String userId) async {
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get(const GetOptions(source: Source.server));
      final role = effectiveRole(profile.data());
      if (!profile.exists) {
        await _auth.signOut();
        throw const AppException(
          'La cuenta inició sesión, pero no tiene un perfil de EventPass. No se asignó un rol automáticamente. Contacta al equipo para revisar el registro.',
        );
      }
      if (profile.data()?['blocked'] == true) {
        await _auth.signOut();
        throw const AppException('Tu acceso a EventPass está bloqueado.');
      }
      if (role == null) {
        await _auth.signOut();
        throw const AppException(
          'El perfil de EventPass tiene un rol inválido. No se modificó la cuenta; contacta al equipo para revisarla.',
        );
      }
      return role;
    } on FirebaseException catch (error) {
      await _auth.signOut();
      throw AppException(
        'No se pudo verificar el rol en Firebase: ${error.message ?? error.code}.',
        cause: error,
      );
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  String _messageFor(String code) => switch (code) {
    'invalid-email' => 'El correo no tiene un formato válido.',
    'user-not-found' ||
    'invalid-credential' ||
    'wrong-password' => 'No se pudo validar el correo o la contraseña.',
    'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
    'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
    'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
    'user-disabled' =>
      'Esta cuenta está deshabilitada en Firebase Authentication.',
    'too-many-requests' => 'Firebase bloqueó temporalmente los intentos. Espera y vuelve a intentarlo.',
    'operation-not-allowed' =>
      'El acceso con correo y contraseña no está habilitado en Firebase.',
    _ => 'No se pudo completar la solicitud. Inténtalo nuevamente.',
  };
}
