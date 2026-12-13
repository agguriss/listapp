import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

import '../lib/data/local_repository.dart';

void main() {
  test('language persists alongside existing workspace', () async {
    final db = await databaseFactoryMemory.openDatabase('language_test');
    final repo = await LocalRepository.fromDatabase(db);
    expect(repo.languageName, 'system');
    repo.languageName = 'el';
    await repo.save(themeName: 'dark');
    final restored = await LocalRepository.fromDatabase(db);
    expect(restored.languageName, 'el');
    expect(restored.themeName, 'dark');
    await restored.close();
  });
}
