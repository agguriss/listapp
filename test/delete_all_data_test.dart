import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sembast/sembast_io.dart';
import 'package:my_list_app/data/backup_export.dart';
import 'package:my_list_app/data/local_repository.dart';
import 'package:my_list_app/models/list_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'clear lists, items and groups, preserve preferences and persistence',
    () async {
      final dir = await Directory.systemTemp.createTemp('phils_delete_test_');
      final path = p.join(dir.path, 'lists.db');
      LocalRepository? repo;
      try {
        final first = await LocalRepository.fromDatabase(
          await databaseFactoryIo.openDatabase(path),
        );
        repo = first;
        final group = ListGroup(
          title: 'Collection',
          description: 'Group notes',
        );
        first.groups.addAll([group, ListGroup(title: 'Empty group')]);
        first.lists.addAll([
          MyList(
            title: 'Grouped',
            description: 'Notes',
            groupId: group.id,
            items: [ListItem(title: 'Item', description: 'Details')],
          ),
          MyList(title: 'Independent'),
        ]);
        first.languageName = 'el';
        await first.save(themeName: 'dark');
        expect(first.status.value, SaveStatus.saved);
        final backup = createBackup(first);
        expect(decodeListTransfer(backup.bytes).lists.length, 2);
        expect(decodeListTransfer(backup.bytes).groups.length, 2);
        expect(await first.deleteAllListData(), isTrue);
        expect(first.lists, isEmpty);
        expect(first.groups, isEmpty);
        expect(first.status.value, SaveStatus.saved);
        expect(first.themeName, 'dark');
        expect(first.languageName, 'el');
        await first.close();
        repo = null;
        final reopened = await LocalRepository.fromDatabase(
          await databaseFactoryIo.openDatabase(path),
        );
        repo = reopened;
        expect(reopened.lists, isEmpty);
        expect(reopened.groups, isEmpty);
        expect(reopened.themeName, 'dark');
        expect(reopened.languageName, 'el');
        expect(await reopened.deleteAllListData(), isTrue);
      } finally {
        await repo?.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
