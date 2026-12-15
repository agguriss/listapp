import '../models/list_models.dart';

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

// Selective list transfer. The legacy createBackup API stays available for
// compatibility with older tests and exported files.
const int maxListTransferBytes = 20 * 1024 * 1024;

class ListTransfer {
  final List<MyList> lists;
  final List<ListGroup> groups;
  const ListTransfer(this.lists, this.groups);
}

BackupExport createListExport(
  LocalRepository repository,
  Set<String> selectedIds, {
  DateTime? now,
}) {
  final lists = repository.lists
      .where((list) => selectedIds.contains(list.id))
      .toList();
  if (lists.isEmpty || lists.length != selectedIds.length) {
    throw ArgumentError('Select existing lists');
  }
  final groupIds = lists
      .map((list) => list.groupId)
      .whereType<String>()
      .toSet();
  final groups = repository.groups
      .where((group) => groupIds.contains(group.id))
      .toList();
  if (groups.length != groupIds.length) {
    throw const FormatException('Unknown group reference');
  }
  final time = (now ?? DateTime.now()).toUtc();
  final stamp = time
      .toIso8601String()
      .replaceAll(':', '-')
      .replaceAll('.', '-');
  final bytes = Uint8List.fromList(
    utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'format': 'phils-lists-transfer',
        'schema': groups.isEmpty ? 1 : 2,
        'exportedAt': time.toIso8601String(),
        'groups': groups.map((group) => group.toJson()).toList(),
        'lists': lists.map((list) => list.toJson()).toList(),
      }),
    ),
  );
  if (bytes.length > maxListTransferBytes) {
    throw const FormatException('Transfer exceeds size limit');
  }
  return BackupExport('PhilsLists_$stamp.json', bytes);
}

// Accept both the selective transfer format and legacy schema 1/2 backups.
// Validate the complete file before offering any import choices.
ListTransfer decodeListTransfer(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > maxListTransferBytes) {
    throw const FormatException('Invalid transfer size');
  }
  final text = utf8.decode(bytes);
  final root = jsonDecode(text.startsWith('\uFEFF') ? text.substring(1) : text);
  if (root is! Map<String, dynamic> ||
      (root['schema'] != 1 && root['schema'] != 2) ||
      (root['format'] != null && root['format'] != 'phils-lists-transfer') ||
      root['lists'] is! List) {
    throw const FormatException('Unsupported list transfer');
  }
  final rawGroups = root['groups'] ?? const [];
  if (rawGroups is! List) throw const FormatException('Invalid groups');
  final groups = rawGroups
      .map(
        (value) => ListGroup.fromJson(Map<String, dynamic>.from(value as Map)),
      )
      .toList();
  final lists = (root['lists'] as List)
      .map((value) => MyList.fromJson(Map<String, dynamic>.from(value as Map)))
      .toList();
  final ids = <String>{};
  final groupIds = <String>{};
  void checkId(String id) {
    if (id.trim().isEmpty || !ids.add(id)) {
      throw const FormatException('Missing or duplicate ID');
    }
  }

  for (final group in groups) {
    checkId(group.id);
    groupIds.add(group.id);
  }
  for (final list in lists) {
    checkId(list.id);
    if (list.groupId != null && !groupIds.contains(list.groupId)) {
      throw const FormatException('Unknown group reference');
    }
    for (final item in list.items) {
      checkId(item.id);
    }
  }
  return ListTransfer(lists, groups);
}

// Imports are additive. New IDs prevent overwriting existing records or
// introducing duplicate identities, even when importing the same file twice.
// Build the whole batch before mutating the repository. The caller saves once.
int importListCopies(
  LocalRepository repository,
  ListTransfer transfer,
  Set<String> selectedIds,
) {
  final selected = transfer.lists
      .where((list) => selectedIds.contains(list.id))
      .toList();
  if (selected.isEmpty || selected.length != selectedIds.length) {
    throw ArgumentError('Select existing lists');
  }
  final requiredGroups = selected
      .map((list) => list.groupId)
      .whereType<String>()
      .toSet();
  final groups = <String, ListGroup>{
    for (final group in transfer.groups)
      if (requiredGroups.contains(group.id))
        group.id: ListGroup(title: group.title, description: group.description),
  };
  if (groups.length != requiredGroups.length) {
    throw const FormatException('Unknown group reference');
  }
  final copies = selected
      .map(
        (list) => MyList(
          title: list.title,
          description: list.description,
          groupId: groups[list.groupId]?.id,
          items: list.items
              .map(
                (item) =>
                    ListItem(title: item.title, description: item.description),
              )
              .toList(),
        ),
      )
      .toList();
  repository.groups.addAll(groups.values);
  repository.lists.addAll(copies);
  return copies.length;
}
