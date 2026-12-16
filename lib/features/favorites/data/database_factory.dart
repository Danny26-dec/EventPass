import 'package:sqflite/sqflite.dart';

import 'database_factory_native.dart'
    if (dart.library.js_interop) 'database_factory_web.dart'
    as platform;

DatabaseFactory eventPassDatabaseFactory() =>
    platform.eventPassDatabaseFactory();
