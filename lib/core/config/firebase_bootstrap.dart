import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

abstract final class FirebaseBootstrap {
  static Future<bool> initializeIfConfigured() async {
    const local = bool.fromEnvironment('EVENTPASS_LOCAL_FIREBASE');
    await Firebase.initializeApp(
      options: local
          ? const FirebaseOptions(
              apiKey: 'demo-api-key',
              appId: '1:1234567890:web:1234567890abcdef',
              messagingSenderId: '1234567890',
              projectId: 'demo-eventpass',
            )
          : DefaultFirebaseOptions.currentPlatform,
    );
    if (local) {
      const firestorePort = int.fromEnvironment(
        'EVENTPASS_FIRESTORE_PORT',
        defaultValue: 8080,
      );
      const authPort = int.fromEnvironment(
        'EVENTPASS_AUTH_PORT',
        defaultValue: 9099,
      );
      FirebaseFirestore.instance.useFirestoreEmulator(
        '127.0.0.1',
        firestorePort,
      );
      await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', authPort);
    }
    return true;
  }
}
