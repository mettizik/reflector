import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Routes sqflite to the WebAssembly SQLite implementation in the browser.
Future<void> initDbPlatform() async {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
}
