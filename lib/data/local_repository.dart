import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';

import '../models/list_models.dart';
import 'database_stub.dart'
    if (dart.library.io) 'database_native.dart'
    if (dart.library.js_interop) 'database_web.dart';

enum SaveStatus { saved, saving, failed }

/// One atomic snapshot is sufficient for a small personal list collection.
/// The format is versioned; IDs and nested list order survive every restart.
/// UI objects stay mutable, but the encoded snapshot is captured immediately
/// on each edit. A queue prevents older async writes overtaking newer writes.
class LocalRepository {
  static final _record = StoreRef<String, String>.main().record('workspace');
  final Database _db;
  final List<MyList> lists;
  final List<ListGroup> groups = <ListGroup>[];

  List<MyList> listsInGroup(String? groupId) =>
      lists.where((list) => list.groupId == groupId).toList();

  void moveListToGroup(MyList list, String? groupId) {
    if (!lists.contains(list)) {
      throw ArgumentError('List is not in this workspace');
    }
    if (groupId != null && !groups.any((group) => group.id == groupId)) {
      throw ArgumentError('Unknown group');
    }
    list.groupId = groupId;
  }

  void removeGroup(ListGroup group) {
    if (!groups.remove(group)) return;
    for (final list in lists) {
      if (list.groupId == group.id) list.groupId = null;
    }
  }

  String themeName;
  String languageName = 'system';
  final ValueNotifier<SaveStatus> status = ValueNotifier(SaveStatus.saved);

  Future<void> _tail = Future<void>.value();
  int _revision = 0;

  LocalRepository._(this._db, this.lists, this.themeName);

  static Future<LocalRepository> open() async {
    final db = await openLocalDatabase();
    try {
      return await fromDatabase(db);
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  /// Also allows testing against an in-memory or temporary database.
  static Future<LocalRepository> fromDatabase(Database db) async {
    final stored = await _record.get(db);
    if (stored == null) return LocalRepository._(db, [], 'system');
    final decoded = jsonDecode(stored) as Map<String, dynamic>;
    if (decoded['schema'] != 1 && decoded['schema'] != 2) {
      throw const FormatException('Unsupported local database schema');
    }
    final lists = (decoded['lists'] as List)
        .map(
          (value) => MyList.fromJson(Map<String, dynamic>.from(value as Map)),
        )
        .toList();
    final groups = ((decoded['groups'] as List?) ?? const [])
        .map(
          (value) =>
              ListGroup.fromJson(Map<String, dynamic>.from(value as Map)),
        )
        .toList();
    final theme = decoded['theme'] as String;
    // Fail closed on damaged or unsupported data instead of replacing it.
    final ids = <String>{};
    final groupIds = <String>{};
    for (final group in groups) {
      if (group.id.isEmpty || !ids.add(group.id)) {
        throw const FormatException('Invalid or duplicate group ID');
      }
      groupIds.add(group.id);
    }
    for (final list in lists) {
      if (list.groupId != null && !groupIds.contains(list.groupId)) {
        throw const FormatException('List references an unknown group');
      }
    }
    for (final list in lists) {
      if (list.id.isEmpty || !ids.add(list.id)) {
        throw const FormatException('Invalid or duplicate list ID');
      }
      for (final item in list.items) {
        if (item.id.isEmpty || !ids.add(item.id)) {
          throw const FormatException('Invalid or duplicate item ID');
        }
      }
    }
    return LocalRepository._(db, lists, theme)
      ..groups.addAll(groups)
      ..languageName =
          const ['system', 'en', 'el'].contains(decoded['language'])
          ? decoded['language'] as String
          : 'system';
  }

  /// Save failures are surfaced in the UI and can be retried. They do not
  /// discard edits in memory or silently report a successful write.
  Future<void> save({String? themeName}) {
    if (themeName != null) this.themeName = themeName;
    final snapshot = jsonEncode({
      'schema': groups.isEmpty ? 1 : 2,
      'theme': this.themeName,
      'language': languageName,
      'groups': groups
          .map(
            (group) =>
                (group.toJson()..['duplicateIndex'] = group.duplicateIndex),
          )
          .toList(),
      'lists': lists
          .map(
            (list) => (list.toJson()..['duplicateIndex'] = list.duplicateIndex),
          )
          .toList(),
    });
    final revision = ++_revision;
    status.value = SaveStatus.saving;
    _tail = _tail.then((_) async {
      try {
        await _record.put(_db, snapshot);
        if (revision == _revision) status.value = SaveStatus.saved;
      } catch (error) {
        // Avoid logging list contents or snapshots.
        debugPrint('Local save failed: ${error.runtimeType}');
        if (revision == _revision) status.value = SaveStatus.failed;
      }
    });
    return _tail;
  }

  /// Clear list content without changing appearance or language preferences.
  /// Called after explicit UI confirmation, with other edit actions blocked.
  /// Restore the previous in-memory workspace if persistence fails.
  Future<bool> deleteAllListData() async {
    final oldLists = List<MyList>.of(lists);
    final oldGroups = List<ListGroup>.of(groups);
    lists.clear();
    groups.clear();
    try {
      await save();
      if (status.value == SaveStatus.saved) return true;
    } catch (_) {
      // Restore below even if serialization or the save queue throws.
    }
    lists
      ..clear()
      ..addAll(oldLists);
    groups
      ..clear()
      ..addAll(oldGroups);
    try {
      await save();
    } catch (_) {
      status.value = SaveStatus.failed;
    }
    return false;
  }

  Future<void> retry() => save();

  Future<void> close() async {
    await _tail;
    await _db.close();
    status.dispose();
  }
}
