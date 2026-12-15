import 'dart:convert';
import 'dart:typed_data';

import 'local_repository.dart';

class BackupExport {
  final String fileName;
  final Uint8List bytes;
  const BackupExport(this.fileName, this.bytes);
}

/// Snapshot the current workspace synchronously, including unsaved edits.
BackupExport createBackup(LocalRepository repository, {DateTime? now}) {
  final time = (now ?? DateTime.now()).toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  final stamp =
      '${time.year}-${two(time.month)}-${two(time.day)}_'
      '${two(time.hour)}-${two(time.minute)}-${two(time.second)}';
  final data = {
    'schema': repository.groups.isEmpty ? 1 : 2,
    'exportedAt': time.toUtc().toIso8601String(),
    'theme': repository.themeName,
    'language': repository.languageName,
    'groups': repository.groups.map((group) => group.toJson()).toList(),
    'lists': repository.lists.map((list) => list.toJson()).toList(),
  };
  final json = const JsonEncoder.withIndent('  ').convert(data);
  return BackupExport(
    'PhilsLists_Backup_$stamp.json',
    Uint8List.fromList(utf8.encode(json)),
  );
}
