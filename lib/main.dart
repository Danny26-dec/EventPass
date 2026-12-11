import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseReady = await FirebaseBootstrap.initializeIfConfigured();
  runApp(EventPassApp(firebaseReady: firebaseReady));
}
