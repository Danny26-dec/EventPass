import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Firebase is initialized only when the app is launched with its own project's
/// public client configuration. Never put admin credentials or service keys here.
abstract final class FirebaseBootstrap {
  static Future<bool> initializeIfConfigured() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    return true;
  }
}
