import 'dart:io';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:squiggle_flutter/database/app_database.dart';

/// Opens the database in the application support directory.
Future<AppDatabase> openAppDatabase() async {
  final supportDirectory = await getApplicationSupportDirectory();
  final directory = Directory('${supportDirectory.path}/Squiggle');
  await directory.create(recursive: true);
  return openAppDatabaseFile(File('${directory.path}/squiggle.db'));
}

/// On-disk database in WAL mode, queried from a background isolate.
AppDatabase openAppDatabaseFile(File file) => AppDatabase(
  NativeDatabase.createInBackground(file, setup: _configureConnection),
);

void _configureConnection(Database database) {
  database
    ..execute('PRAGMA journal_mode = WAL')
    ..execute('PRAGMA busy_timeout = 5000');
}
