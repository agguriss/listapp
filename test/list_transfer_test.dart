import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sembast/sembast_io.dart';

import '../lib/data/backup_export.dart';
import '../lib/data/local_repository.dart';
import '../lib/models/list_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'selected lists, groups, descriptions, safe copies and persistence',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'phils_transfer_',
      );
      final path = p.join(directory.path, 'lists.db');
      var repo = await LocalRepository.fromDatabase(
        await databaseFactoryIo.openDatabase(path),
      );
      try {
        final group = ListGroup(title: 'Beers', description: 'Collection');
        final a = MyList(
          title: 'Greek',
          description: 'Favorites',
          groupId: group.id,
          items: [ListItem(title: 'Item 10', description: '330 ml')],
        );
        final b = MyList(title: 'Independent');
        final c = MyList(title: 'Not selected');
        repo.groups.add(group);
        repo.lists.addAll([a, b, c]);
        final file = createListExport(repo, {a.id, b.id});
        final data = decodeListTransfer(file.bytes);
        expect(data.lists.map((x) => x.id), [a.id, b.id]);
        expect(data.groups.single.id, group.id);
        expect(decodeListTransfer(createBackup(repo).bytes).lists.length, 3);
        expect(importListCopies(repo, data, {a.id, b.id}), 2);
        expect(repo.lists.length, 5);
        expect(repo.groups.length, 2);
        final copy = repo.lists[3];
        expect(copy.id, isNot(a.id));
        expect(copy.groupId, isNot(group.id));
        expect(copy.groupId, repo.groups.last.id);
        expect(copy.description, a.description);
        expect(copy.items.single.id, isNot(a.items.single.id));
        expect(copy.items.single.description, a.items.single.description);
        expect(repo.lists.last.groupId, isNull);
        expect(repo.groups.last.description, 'Collection');
        await repo.save();
        expect(repo.status.value, SaveStatus.saved);
        await repo.close();
        repo = await LocalRepository.fromDatabase(
          await databaseFactoryIo.openDatabase(path),
        );
        expect(repo.lists.length, 5);
        expect(repo.groups.length, 2);
        expect(repo.lists[3].groupId, repo.groups.last.id);
      } finally {
        await repo.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('invalid transfer rejected and old independent backup supported', () {
    Uint8List encode(Object value) =>
        Uint8List.fromList(utf8.encode(jsonEncode(value)));
    final a = MyList(title: 'Old');
    expect(
      decodeListTransfer(
        encode({
          'schema': 1,
          'lists': [a.toJson()],
        }),
      ).lists.single.title,
      'Old',
    );
    expect(
      () => decodeListTransfer(encode({'schema': 99, 'lists': []})),
      throwsFormatException,
    );
    expect(
      () => decodeListTransfer(
        encode({
          'schema': 1,
          'lists': [a.toJson(), a.toJson()],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeListTransfer(
        encode({
          'schema': 2,
          'lists': [a.toJson()..['groupId'] = 'missing'],
        }),
      ),
      throwsFormatException,
    );
  });
}
