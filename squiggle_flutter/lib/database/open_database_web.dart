import 'package:drift/wasm.dart';
import 'package:squiggle_flutter/database/app_database.dart';

/// Opens the browser database. Drift picks the best storage the browser
/// offers (OPFS or IndexedDB). Both assets are served from `web/`.
Future<AppDatabase> openAppDatabase() async {
  final result = await WasmDatabase.open(
    databaseName: 'squiggle',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
  );
  return AppDatabase(result.resolvedExecutor);
}
