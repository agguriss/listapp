import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sembast/sembast_io.dart';

import '../lib/data/backup_export.dart';
import '../lib/data/local_repository.dart';
import '../lib/models/list_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late String databasePath;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('phils_groups_test_');
    databasePath = p.join(directory.path, 'groups.db');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  Future<LocalRepository> open() async => LocalRepository.fromDatabase(
    await databaseFactoryIo.openDatabase(databasePath),
  );

  test(
    'old data remains independent; groups, membership, IDs and backups persist',
    () async {
      final db = await databaseFactoryIo.openDatabase(databasePath);
      final old = MyList(
        title: 'Existing list',
        description: 'Existing description',
        items: [ListItem(title: 'Coffee', description: '250 g')],
      );
      final oldJson = old.toJson()..remove('groupId');
      await StoreRef<String, String>.main()
          .record('workspace')
          .put(
            db,
            jsonEncode({
              'schema': 1,
              'theme': 'dark',
              'language': 'en',
              'lists': [oldJson],
            }),
          );
      await db.close();

      var repo = await open();
      expect(repo.groups, isEmpty);
      expect(repo.listsInGroup(null).single.id, old.id);
      final shopping = ListGroup(title: 'Shopping', description: 'Weekly');
      final work = ListGroup(title: 'Work');
      repo.groups.addAll([shopping, work]);
      repo.moveListToGroup(repo.lists.single, shopping.id);
      final second = MyList(title: 'Independent');
      repo.lists.add(second);
      await repo.save();
      expect(repo.status.value, SaveStatus.saved);
      await repo.close();

      repo = await open();
      expect(repo.groups.map((group) => group.id), [shopping.id, work.id]);
      expect(repo.groups.first.description, 'Weekly');
      final existing = repo.listsInGroup(shopping.id).single;
      expect(existing.id, old.id);
      expect(existing.description, old.description);
      expect(existing.items.single.id, old.items.single.id);
      expect(existing.items.single.description, '250 g');
      expect(repo.listsInGroup(null).single.id, second.id);
      final backup = jsonDecode(
        utf8.decode(createBackup(repo).bytes),
      ) as Map<String, dynamic>;
      expect(backup['schema'], 2);
      expect(
        backup['groups'],
        repo.groups.map((group) => group.toJson()).toList(),
      );
      expect((backup['lists'] as List).first['groupId'], shopping.id);

      expect(
        () => repo.moveListToGroup(existing, 'unknown'),
        throwsArgumentError,
      );
      repo.moveListToGroup(existing, work.id);
      expect(repo.listsInGroup(shopping.id), isEmpty);
      expect(repo.listsInGroup(work.id).single.id, old.id);
      repo.moveListToGroup(existing, null);
      expect(repo.listsInGroup(null).length, 2);
      repo.moveListToGroup(existing, work.id);
      repo.removeGroup(repo.groups.last);
      expect(repo.listsInGroup(null).map((list) => list.id), [
        old.id,
        second.id,
      ]);
      expect(repo.lists.first.items.single.id, old.items.single.id);
      repo.groups.first.title = 'Renamed';
      await repo.save();
      await repo.close();

      repo = await open();
      expect(repo.groups.single.title, 'Renamed');
      expect(repo.listsInGroup(null).length, 2);
      expect(repo.lists.first.items.single.title, 'Coffee');
      await repo.close();
    },
  );
}
