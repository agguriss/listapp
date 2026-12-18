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

// Resolve conflicts against a staged workspace; cancellation never mutates live data.
// A null decision cancels the batch; -1 skips, -2 keeps both, >=0 replaces.
typedef ImportDecision = Future<int?> Function(
  String title,
  bool isGroup,
  List<String> candidates,
);
String _importName(String title) =>
    title.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
int _nextDuplicate(Iterable<int> indices) =>
    indices.fold<int>(0, (a, b) => a > b ? a : b) + 1;

Future<int?> importWithConflicts(
  LocalRepository repository,
  ListTransfer transfer,
  Set<String> selectedIds,
  ImportDecision decide,
) async {
  final groups = List<ListGroup>.of(repository.groups);
  final lists = List<MyList>.of(repository.lists);
  final selected = transfer.lists
      .where((l) => selectedIds.contains(l.id))
      .toList();
  final destinations = <String, String?>{};
  for (final source in transfer.groups) {
    if (!selected.any((l) => l.groupId == source.id)) continue;
    final matches = groups
        .where((g) => _importName(g.title) == _importName(source.title))
        .toList();
    final choice = matches.isEmpty
        ? -2
        : await decide(
            source.title,
            true,
            matches.map((g) => g.displayTitle).toList(),
          );
    if (choice == null) return null;
    if (choice == -1) {
      destinations[source.id] = null;
      continue;
    }
    final old = choice >= 0 ? matches[choice] : null;
    final group = ListGroup(
      id: old?.id,
      title: source.title,
      description: source.description,
      duplicateIndex:
          old?.duplicateIndex ??
          _nextDuplicate(matches.map((g) => g.duplicateIndex)),
    );
    if (old != null) {
      groups[groups.indexOf(old)] = group;
      lists.removeWhere((l) => l.groupId == old.id);
    } else {
      groups.add(group);
    }
    destinations[source.id] = group.id;
  }
  var count = 0;
  for (final source in selected) {
    final destination = destinations[source.groupId];
    if (source.groupId != null && destination == null) continue;
    final matches = lists
        .where(
          (l) =>
              l.groupId == destination &&
              _importName(l.title) == _importName(source.title),
        )
        .toList();
    final choice = matches.isEmpty
        ? -2
        : await decide(
            source.title,
            false,
            matches.map((l) => l.displayTitle).toList(),
          );
    if (choice == null) return null;
    if (choice == -1) continue;
    final old = choice >= 0 ? matches[choice] : null;
    final list = MyList(
      id: old?.id,
      groupId: destination,
      title: source.title,
      description: source.description,
      duplicateIndex:
          old?.duplicateIndex ??
          _nextDuplicate(matches.map((l) => l.duplicateIndex)),
      items: source.items
          .map((i) => ListItem(title: i.title, description: i.description))
          .toList(),
    );
    if (old != null) {
      lists[lists.indexOf(old)] = list;
    } else {
      lists.add(list);
    }
    count++;
  }
  repository.groups
    ..clear()
    ..addAll(groups);
  repository.lists
    ..clear()
    ..addAll(lists);
  return count;
}
