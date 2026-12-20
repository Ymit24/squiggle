import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/database/open_database_native.dart';

void main() {
  group('AppDatabase', () {
    test('enforces foreign keys', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);

      final row = await database
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      expect(row.read<int>('foreign_keys'), 1);
    });

    test('file database uses WAL and persists across reopen', () async {
      final directory = await Directory.systemTemp.createTemp('squiggle_db_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/squiggle.sqlite');

      final first = openAppDatabaseFile(file);
      final mode = await first.customSelect('PRAGMA journal_mode').getSingle();
      expect(mode.read<String>('journal_mode'), 'wal');
      await first.appStateDao.setActiveDocumentId('doc-1');
      await first.close();

      final second = openAppDatabaseFile(file);
      addTearDown(second.close);
      expect(await second.appStateDao.activeDocumentId(), 'doc-1');
    });

    for (final version in [3, 4]) {
      test(
        'upgrades a version $version database and keeps documents',
        () async {
          final directory = await Directory.systemTemp.createTemp(
            'squiggle_db_',
          );
          addTearDown(() => directory.delete(recursive: true));
          final file = File('${directory.path}/squiggle.sqlite');

          final old = openAppDatabaseFile(file);
          final info = await old.documentsDao.create(name: 'Old');
          for (final statement in [
            'DROP TABLE document_views',
            'ALTER TABLE document_metadata ADD COLUMN preview_png BLOB NULL',
            if (version == 4)
              'CREATE TABLE document_previews (document_id TEXT NOT NULL '
                  'REFERENCES document_metadata (id) ON DELETE CASCADE, '
                  'body TEXT NOT NULL, PRIMARY KEY (document_id))',
            'PRAGMA user_version = $version',
          ]) {
            await old.customStatement(statement);
          }
          await old.close();

          final upgraded = openAppDatabaseFile(file);
          addTearDown(upgraded.close);
          final stored = await upgraded.documentsDao.load(info.id);
          expect(stored!.name, 'Old');
          expect(stored.session.camera, isNull);
          await upgraded.documentsDao.save(info.id, stored);
          final schema = await upgraded
              .customSelect("SELECT group_concat(sql) AS s FROM sqlite_master")
              .getSingle();
          expect(schema.read<String>('s'), isNot(contains('preview')));
        },
      );
    }

    test('seeds grid-lines-visible preference to lines on create', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);

      expect(
        await database.preferencesDao.getValue('grid-lines-visible'),
        'lines',
      );
    });
  });
}
