import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sembast/sembast_io.dart';

import '../lib/data/local_repository.dart';
import '../lib/models/list_models.dart';

void main() {
  late Directory directory;
  late String databasePath;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('phils_lists_test_');
    databasePath = p.join(directory.path, 'test.db');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  Future<LocalRepository> open() async => LocalRepository.fromDatabase(
    await databaseFactoryIo.openDatabase(databasePath),
  );

  test(
    'creates an empty workspace, persists all changes and restores UUIDs',
    () async {
      var repo = await open();
      expect(repo.lists, isEmpty);
      expect(repo.themeName, 'system');
      final milk = ListItem(title: 'Milk', description: '1 litre');
      final list = MyList(title: 'Shopping', items: [milk]);
      final second = MyList(title: 'Books');
      repo.lists.addAll([list, second]);
      await repo.save(themeName: 'dark');
      expect(repo.status.value, SaveStatus.saved);
      await repo.close();

      repo = await open();
      expect(repo.themeName, 'dark');
      expect(repo.lists.map((x) => x.id), [list.id, second.id]);
      expect(repo.lists.first.items.single.id, milk.id);
      expect(repo.lists.first.items.single.description, '1 litre');

      repo.lists.first.title = 'Groceries';
      repo.lists.first.items.single.title = 'Oat milk';
      repo.lists.first.items.single.description = '2 litres';
      repo.lists.removeLast();
      await repo.save();
      await repo.close();
      repo = await open();
      expect(repo.lists.single.title, 'Groceries');
      expect(repo.lists.single.items.single.title, 'Oat milk');
      expect(repo.lists.single.items.single.description, '2 litres');
      expect(repo.lists.single.items.single.id, milk.id);
      repo.lists.single.items.clear();
      await repo.save();
      await repo.close();
      repo = await open();
      expect(repo.lists.single.items, isEmpty);
      repo.lists.clear();
      await repo.save();
      await repo.close();
      repo = await open();
      expect(repo.lists, isEmpty);
      await repo.close();
    },
  );

  test(
    'rapid saves restore the latest edit, not an earlier snapshot',
    () async {
      var repo = await open();
      final list = MyList(title: 'First');
      repo.lists.add(list);
      final first = repo.save();
      list.title = 'Second';
      final second = repo.save(themeName: 'light');
      list.title = 'Final';
      final third = repo.save(themeName: 'dark');
      await Future.wait([first, second, third]);
      expect(repo.status.value, SaveStatus.saved);
      await repo.close();
      repo = await open();
      expect(repo.lists.single.title, 'Final');
      expect(repo.themeName, 'dark');
      await repo.close();
    },
  );

  test(
    'rejects unsupported schema without overwriting existing data',
    () async {
      final db = await databaseFactoryIo.openDatabase(databasePath);
      final record = StoreRef<String, String>.main().record('workspace');
      final incompatible = jsonEncode({
        'schema': 999,
        'theme': 'dark',
        'lists': [],
      });
      await record.put(db, incompatible);
      await expectLater(
        LocalRepository.fromDatabase(db),
        throwsFormatException,
      );
      expect(await record.get(db), incompatible);
      await db.close();
    },
  );
}
