import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import '../lib/data/backup_export.dart';
import '../lib/data/local_repository.dart';
import '../lib/models/list_models.dart';

void main() {
  test('backup preserves data, order, IDs, theme and timestamp', () async {
    final repo = await LocalRepository.fromDatabase(
      await databaseFactoryMemory.openDatabase('backup_test'),
    );
    addTearDown(repo.close);
    final item = ListItem(title: 'Καφές', description: '☕');
    final list = MyList(title: 'Shopping', items: [item]);
    repo.lists.addAll([list, MyList(title: 'Books')]);
    repo.themeName = 'dark';
    final time = DateTime(2026, 12, 13, 4, 5, 6);
    final backup = createBackup(repo, now: time);
    expect(backup.fileName, 'PhilsLists_Backup_2026-12-13_04-05-06.json');
    final json = jsonDecode(utf8.decode(backup.bytes)) as Map<String, dynamic>;
    expect(json['schema'], 1);
    expect(json['exportedAt'], time.toUtc().toIso8601String());
    expect(json['theme'], 'dark');
    expect(json['lists'], repo.lists.map((list) => list.toJson()).toList());
    repo.lists.clear();
    expect((json['lists'] as List).length, 2);
  });
}
