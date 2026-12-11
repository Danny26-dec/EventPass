import 'package:firebase_auth/firebase_auth.dart';

/// Identificador usado para los datos locales cuando la app corre sin Firebase
/// (modo de muestra). Así los favoritos también se pueden probar sin cuenta.
const sampleUserId = 'usuario-de-muestra';

/// Devuelve el UID de la cuenta activa, el usuario de muestra si Firebase no
/// está configurado, o `null` si hay Firebase pero nadie inició sesión.
String? currentUserId({required bool firebaseReady}) =>
    firebaseReady ? FirebaseAuth.instance.currentUser?.uid : sampleUserId;
