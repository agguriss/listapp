$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path
if (-not (Test-Path -LiteralPath (Join-Path $root 'pubspec.yaml'))) {
    throw 'Run this script from the Flutter project root.'
}
$paths = [ordered]@{
    Models = 'lib\models\list_models.dart'
    Repo = 'lib\data\local_repository.dart'
    Backup = 'lib\data\backup_export.dart'
    Home = 'lib\screens\home_page.dart'
    Card = 'lib\widgets\list_card.dart'
}
$original = @{}
$source = @{}
foreach ($key in $paths.Keys) {
    $path = Join-Path $root $paths[$key]
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing $path" }
    $original[$key] = [IO.File]::ReadAllText($path)
    $source[$key] = $original[$key].Replace("`r`n", "`n")
}
if ($source.Models.Contains('class ListGroup') -or $source.Home.Contains('ListGroup? group')) {
    throw 'Groups already present or partially installed. No files changed.'
}
if (-not $source.Home.Contains('_compareNaturalTitles') -or -not $source.Home.Contains('_ListSortMode') -or -not $source.Home.Contains('_alphabeticalItemListIds') -or -not $source.Home.Contains('_showSortNotice')) {
    throw 'Expected existing sorting and notification patches. No files changed.'
}
if (-not $source.Models.Contains('String description;') -or -not $source.Home.Contains('initialDescription')) {
    throw 'Expected list description support. No files changed.'
}
function Replace-One {
    param([string]$SourceText, [string]$Pattern, [string]$Replacement, [string]$Label)
    $matchesFound = [regex]::Matches($SourceText, $Pattern)
    if ($matchesFound.Count -ne 1) {
        throw "Could not safely apply $Label (found $($matchesFound.Count) matches). No files changed."
    }
    $hit = $matchesFound[0]
    return $SourceText.Substring(0, $hit.Index) + $Replacement + $SourceText.Substring($hit.Index + $hit.Length)
}

$source.Models = Replace-One $source.Models '(class MyList\s*\{\s*final String id;)' @'
class MyList {
  final String id;
  String? groupId;
'@ 'list group membership'

$source.Models = Replace-One $source.Models '(MyList\(\{\s*String\? id,)' @'
MyList({
    String? id,
    this.groupId,
'@ 'list constructor'

$source.Models = Replace-One $source.Models '(factory MyList\.fromJson\(Map<String, dynamic> json\)\s*=>\s*MyList\(\s*id: json\[\x27id\x27\] as String,)' @'
factory MyList.fromJson(Map<String, dynamic> json) => MyList(
    id: json['id'] as String,
    groupId: json['groupId'] as String?,
'@ 'load membership'

$source.Models = Replace-One $source.Models '''items'':\s*items\.map\(\(item\) => item\.toJson\(\)\)\.toList\(\),' @'
if (groupId != null) 'groupId': groupId,
    'items': items.map((item) => item.toJson()).toList(),
'@ 'save membership'

$source.Repo = Replace-One $source.Repo 'final List<MyList> lists;' @'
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
'@ 'group storage and operations'

$source.Repo = Replace-One $source.Repo 'if \(decoded\[\x27schema\x27\] != 1\) \{' @'
if (decoded['schema'] != 1 && decoded['schema'] != 2) {
'@ 'accept both old and grouped snapshots'

$source.Repo = Replace-One $source.Repo '''schema'':\s*1,' @'
'schema': groups.isEmpty ? 1 : 2,
'@ 'protect grouped data from old builds'

$source.Backup = Replace-One $source.Backup '''schema'':\s*1,' @'
'schema': repository.groups.isEmpty ? 1 : 2,
'@ 'version grouped backups'

$source.Repo = Replace-One $source.Repo 'final theme = decoded\[\x27theme\x27\] as String;' @'
final groups = ((decoded['groups'] as List?) ?? const [])
        .map((value) => ListGroup.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList();
    final theme = decoded['theme'] as String;
'@ 'load existing and new databases'

$source.Repo = Replace-One $source.Repo 'final ids = <String>\{\};' @'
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
'@ 'validate references'

$source.Repo = Replace-One $source.Repo 'return LocalRepository\._\(db, lists, theme\)' @'
return LocalRepository._(db, lists, theme)
      ..groups.addAll(groups)
'@ 'restore groups'

$source.Repo = Replace-One $source.Repo '''lists'':\s*lists\.map\(\(list\) => list\.toJson\(\)\)\.toList\(\),' @'
'groups': groups.map((group) => group.toJson()).toList(),
      'lists': lists.map((list) => list.toJson()).toList(),
'@ 'save groups atomically'

$source.Backup = Replace-One $source.Backup '''lists'':\s*repository\.lists\.map\(\(list\) => list\.toJson\(\)\)\.toList\(\),' @'
'groups': repository.groups.map((group) => group.toJson()).toList(),
    'lists': repository.lists.map((list) => list.toJson()).toList(),
'@ 'backup groups and membership'

$source.Home = Replace-One $source.Home 'final LocalRepository repository;' @'
final LocalRepository repository;
  final ListGroup? group;
'@ 'group page argument'

$source.Home = Replace-One $source.Home 'required this\.repository,' @'
required this.repository,
    this.group,
'@ 'optional group page constructor'

$source.Home = Replace-One $source.Home 'List<MyList> get lists\s*=>\s*widget\.repository\.lists\s*;' @'
List<MyList> get lists => widget.repository.listsInGroup(widget.group?.id);
  List<ListGroup> get _groups => widget.repository.groups;
'@ 'scope lists to page'

$source.Home = Replace-One $source.Home '\blists\.add\(\s*MyList\(' @'
widget.repository.lists.add(
        MyList(
          groupId: widget.group?.id,
'@ 'create lists in current group'

$source.Home = Replace-One $source.Home '\blists\.removeWhere\(\(item\) => item\.id == list\.id\);' @'
widget.repository.lists.removeWhere((item) => item.id == list.id);
'@ 'delete from canonical data'

$source.Home = Replace-One $source.Home '  Future<void> addList\(\) async\s*\{' @'

  String _groupText(String en, String el) => greek(context) ? el : en;

  List<MyList> _members(ListGroup group) =>
      widget.repository.listsInGroup(group.id);

  int _groupItemCount(ListGroup group) =>
      _members(group).fold<int>(0, (total, list) => total + list.items.length);

  List<ListGroup> _visibleGroups(ListSearch search) {
    if (widget.group != null) return <ListGroup>[];
    final result = _groups.where((group) {
      if (!search.isActive) return true;
      if (search.mode == SearchMode.list &&
          group.title.toLowerCase().contains(search.term)) return true;
      if (search.mode == SearchMode.description &&
          group.description.toLowerCase().contains(search.term)) return true;
      return _members(group).any(search.matchesList);
    }).toList();
    if (_listSortMode != _ListSortMode.defaultOrder) {
      final positions = <String, int>{
        for (var i = 0; i < _groups.length; i++) _groups[i].id: i,
      };
      result.sort((a, b) {
        final order = _listSortMode == _ListSortMode.alphabetical
            ? _compareNaturalTitles(a.title, b.title)
            : _groupItemCount(b).compareTo(_groupItemCount(a));
        return order != 0 ? order : positions[a.id]!.compareTo(positions[b.id]!);
      });
    }
    return result;
  }

  Future<void> _openGroup(ListGroup group) async {
    _searchFocusNode.unfocus();
    clearSelection();
    if (!_groups.contains(group)) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          themeMode: widget.themeMode,
          language: widget.language,
          repository: widget.repository,
          onDataChanged: widget.onDataChanged,
          group: group,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _editGroup([ListGroup? group]) async {
    final result = await showInputDialog(
      title: group == null
          ? _groupText('New group', 'Νέα ομάδα')
          : _groupText('Edit group', 'Επεξεργασία ομάδας'),
      hint: _groupText('Enter group name', 'Όνομα ομάδας'),
      action: group == null ? tr(context, 'Create') : tr(context, 'Save'),
      initialValue: group?.title ?? '',
      initialDescription: group?.description ?? '',
    );
    if (!mounted || result == null) return;
    final title = (result['title'] ?? '').trim();
    if (validateListName(title) != null) return;
    final description = (result['description'] ?? '').trim();
    setState(() {
      if (group == null) {
        _groups.add(ListGroup(title: title, description: description));
        _searchController.clear();
        _searchVisible = false;
        _searchQuery = '';
      } else {
        group.title = title;
        group.description = description;
      }
      _selectedListId = null;
    });
    widget.onDataChanged();
  }

  Future<void> _deleteGroup(ListGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_groupText('Delete group?', 'Διαγραφή ομάδας;')),
        content: Text(_groupText(
          'Delete "${group.title}"? Its lists will return to My Lists. No lists or items will be deleted.',
          'Διαγραφή «${group.title}»; Οι λίστες θα επιστρέψουν στην αρχική οθόνη. Καμία λίστα ή στοιχείο δεν θα διαγραφεί.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr(dialogContext, 'Delete')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => widget.repository.removeGroup(group));
    widget.onDataChanged();
  }

  Future<void> _moveList(MyList list) async {
    _searchFocusNode.unfocus();
    final destination = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_groupText('Move list', 'Μετακίνηση λίστας')),
        children: [
          if (list.groupId != null)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, ''),
              child: Text(_groupText('My Lists (no group)', 'Αρχική οθόνη (χωρίς ομάδα)')),
            ),
          for (final group in _groups)
            if (group.id != list.groupId)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, group.id),
                child: Text(group.title),
              ),
          if (_groups.isEmpty && list.groupId == null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_groupText('Create a group first.', 'Δημιουργήστε πρώτα μια ομάδα.')),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel')),
          ),
        ],
      ),
    );
    if (!mounted || destination == null || !lists.contains(list)) return;
    setState(() {
      widget.repository.moveListToGroup(list, destination.isEmpty ? null : destination);
      _selectedListId = null;
    });
    widget.onDataChanged();
  }

  Future<void> _addExistingList() async {
    final group = widget.group;
    if (group == null) return;
    final candidates = widget.repository.lists
        .where((list) => list.groupId != group.id).toList();
    final chosen = await showDialog<MyList>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_groupText('Move an existing list here', 'Μεταφορά υπάρχουσας λίστας εδώ')),
        children: [
          if (candidates.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_groupText('No other lists available.', 'Δεν υπάρχουν άλλες λίστες.')),
            ),
          for (final list in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, list),
              child: Text(list.title),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel')),
          ),
        ],
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      widget.repository.moveListToGroup(chosen, group.id);
      _selectedListId = null;
      _searchController.clear();
      _searchVisible = false;
      _searchQuery = '';
    });
    widget.onDataChanged();
  }

  Future<void> _openAddMenu() async {
    _searchFocusNode.unfocus();
    final isRoot = widget.group == null;
    final action = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(tr(dialogContext, 'Add')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 0),
            child: Text(tr(dialogContext, 'New list')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 1),
            child: Text(isRoot
                ? _groupText('New group', 'Νέα ομάδα')
                : _groupText('Move an existing list here', 'Μεταφορά υπάρχουσας λίστας εδώ')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 0) {
      await addList();
    } else if (action == 1) {
      if (isRoot) {
        await _editGroup();
      } else {
        await _addExistingList();
      }
    }
  }

  Widget _buildGroupCard(ListGroup group) {
    final colors = AppColors.of(context);
    final count = _members(group).length;
    final itemCount = _groupItemCount(group);
    final countLabel = _groupText(
      '$count ${count == 1 ? 'list' : 'lists'} · $itemCount ${itemCount == 1 ? 'item' : 'items'}',
      '$count ${count == 1 ? 'λίστα' : 'λίστες'} · $itemCount ${itemCount == 1 ? 'στοιχείο' : 'στοιχεία'}',
    );
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openGroup(group),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Icon(Icons.folder_outlined, color: colors.ink, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: colors.ink)),
                    if (group.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(group.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: colors.muted)),
                    ],
                    const SizedBox(height: 3),
                    Text(countLabel, style: TextStyle(fontSize: 12, color: colors.muted)),
                  ],
                ),
              ),
              PopupMenuButton<int>(
                icon: Icon(Icons.more_vert_rounded, color: colors.muted),
                tooltip: _groupText('Group actions', 'Ενέργειες ομάδας'),
                onSelected: (action) {
                  if (action == 0) {
                    _editGroup(group);
                  } else {
                    _deleteGroup(group);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text(_groupText('Edit group', 'Επεξεργασία ομάδας'))),
                  PopupMenuItem(value: 1, child: Text(_groupText('Delete group', 'Διαγραφή ομάδας'))),
                ],
              ),
              Icon(Icons.chevron_right_rounded, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> addList() async {
'@ 'group management UI'

$source.Home = Replace-One $source.Home 'style: TextStyle\(fontSize: 11, color: colors\.muted\),\s*\),' @'
style: TextStyle(fontSize: 11, color: colors.muted),
                ),
                if (widget.group == null && _groups.isNotEmpty)
                  Text(
                    _groupText(
                      '${_groups.length} ${_groups.length == 1 ? 'group' : 'groups'}',
                      '${_groups.length} ${_groups.length == 1 ? 'ομάδα' : 'ομάδες'}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: colors.muted),
                  ),
'@ 'group count'

$source.Home = Replace-One $source.Home 'Widget build\(BuildContext context\)\s*\{\s*final colors = AppColors\.of\(context\);\s*final search = currentSearch;\s*final visibleLists = filteredLists;' @'
Widget build(BuildContext context) {
    if (widget.group == null) return _buildHomePage(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _groupSwipeDistance = 0,
      onHorizontalDragUpdate: (details) => _groupSwipeDistance += details.delta.dx,
      onHorizontalDragEnd: (details) {
        if (_groupSwipeDistance > 75 ||
            (_groupSwipeDistance > 25 && (details.primaryVelocity ?? 0) > 500)) {
          Navigator.maybePop(context);
        }
        _groupSwipeDistance = 0;
      },
      child: _buildHomePage(context),
    );
  }

  double _groupSwipeDistance = 0;

  Widget _buildHomePage(BuildContext context) {
    final colors = AppColors.of(context);
    final search = currentSearch;
    final visibleLists = filteredLists;
    final visibleGroups = _visibleGroups(search);
'@ 'group navigation and visible cards'

$source.Home = Replace-One $source.Home 'Text\(\s*appName,\s*style: TextStyle\(\s*fontSize: 28,' @'
Text(
                          widget.group == null
                              ? appName
                              : '${tr(context, 'My Lists')} - ${widget.group!.title}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.group == null ? 28 : 20,
'@ 'group page title'

$source.Home = Replace-One $source.Home 'Text\(\s*(?:tr\(context,\s*)?''Keep everything organized\.''\)?\s*,' @'
Text(
                          widget.group == null
                              ? tr(context, 'Keep everything organized.')
                              : widget.group!.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
'@ 'group description in page header'

$source.Home = Replace-One $source.Home 'icon:\s*Icons\.settings_outlined,\s*tooltip:\s*(?:tr\(context,\s*)?''Settings''\)?\s*,' @'
icon: widget.group == null ? Icons.settings_outlined : Icons.arrow_back_rounded,
                    tooltip: widget.group == null ? tr(context, 'Settings') : tr(context, 'Back'),
'@ 'group back button'

$source.Home = Replace-One $source.Home 'onPressed:\s*openSettings,' @'
onPressed: widget.group == null ? openSettings : () => Navigator.maybePop(context),
'@ 'back navigation'

$source.Home = Replace-One $source.Home 'child:\s*visibleLists\.isEmpty\s*\?' @'
child: visibleLists.isEmpty && visibleGroups.isEmpty
                        ?
'@ 'groups-only home'

$source.Home = Replace-One $source.Home 'child:\s*lists\.isEmpty\s*\?' @'
child: lists.isEmpty && (widget.group != null || _groups.isEmpty)
                                              ?
'@ 'mobile empty state'

$source.Home = Replace-One $source.Home ':\s*lists\.isEmpty\s*\?\s*const EmptyState\(\)' @'
: lists.isEmpty && (widget.group != null || _groups.isEmpty)
                                ? const EmptyState()
'@ 'desktop empty state'

$source.Home = Replace-One $source.Home 'itemCount:\s*visibleLists\.length,' @'
itemCount: visibleGroups.length + visibleLists.length,
'@ 'combined card count'

$source.Home = Replace-One $source.Home 'findChildIndexCallback:\s*\(key\)\s*\{\s*if \(key is ValueKey<String>\)\s*\{\s*final index = visibleLists\.indexWhere\(\s*\(list\) => list\.id == key\.value,?\s*\);\s*return index == -1 \? null : index;\s*\}\s*return null;\s*\},' @'
findChildIndexCallback: (key) {
                                if (key is ValueKey<String>) {
                                  if (key.value.startsWith('group:')) {
                                    final index = visibleGroups.indexWhere((group) => 'group:${group.id}' == key.value);
                                    return index == -1 ? null : index;
                                  }
                                  final index = visibleLists.indexWhere((list) => list.id == key.value);
                                  return index == -1 ? null : visibleGroups.length + index;
                                }
                                return null;
                              },
'@ 'preserve identity when sorting groups and lists'

$source.Home = Replace-One $source.Home 'itemBuilder:\s*\(context, index\)\s*\{\s*final list = visibleLists\[index\];' @'
itemBuilder: (context, index) {
                                if (index < visibleGroups.length) {
                                  final group = visibleGroups[index];
                                  return Padding(
                                    key: ValueKey<String>('group:${group.id}'),
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _buildGroupCard(group),
                                  );
                                }
                                final list = visibleLists[index - visibleGroups.length];
'@ 'render group cards above lists'

$source.Home = Replace-One $source.Home 'onDeleteList:\s*\(\)\s*=>\s*deleteList\(list\),' @'
onDeleteList: () => deleteList(list),
                                      onMoveList: () => _moveList(list),
'@ 'connect list move action'

$source.Home = Replace-One $source.Home 'Text\(\s*(?:tr\(context,\s*)?''My Lists''\)?\s*,\s*maxLines:\s*1,' @'
Text(
                  widget.group == null ? tr(context, 'My Lists') : _groupText('Lists', 'Λίστες'),
                  maxLines: 1,
'@ 'group subheading'

$source.Home = Replace-One $source.Home 'tooltip:\s*(?:tr\(context,\s*)?''New list''\)?\s*,' @'
tooltip: tr(context, 'Add'),
'@ 'add menu tooltip'

$source.Home = Replace-One $source.Home 'onPressed:\s*addList,' @'
onPressed: _openAddMenu,
'@ 'create group or list'

$source.Card = Replace-One $source.Card 'final VoidCallback onDeleteList;' @'
final VoidCallback onDeleteList;
  final VoidCallback? onMoveList;
'@ 'card move callback'

$source.Card = Replace-One $source.Card 'required this\.onDeleteList,' @'
required this.onDeleteList,
    this.onMoveList,
'@ 'card constructor'

$source.Card = Replace-One $source.Card '\bbuildHeader\(\),\s*const SizedBox\(height: 14\),' @'
buildHeader(),
                  if (widget.selected && widget.onMoveList != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: widget.onMoveList,
                        icon: const Icon(Icons.folder_outlined, size: 17),
                        label: Text(greek(context) ? 'Μετακίνηση λίστας' : 'Move list'),
                        style: TextButton.styleFrom(foregroundColor: colors.muted),
                      ),
                    ),
                  const SizedBox(height: 14),
'@ 'move control on selected lists'

$source.Models = $source.Models.TrimEnd() + @'


// Groups are flat collections; lists keep their own stable IDs and items.
class ListGroup {
  final String id;
  String title;
  String description;

  ListGroup({String? id, required this.title, this.description = ''})
      : id = id ?? _uuid.v4();

  factory ListGroup.fromJson(Map<String, dynamic> json) => ListGroup(
        id: json['id'] as String,
        title: json['title'] as String,
        description: (json['description'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
      };
}

'@ + "`n"

$groupTest = @'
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
      await databaseFactoryIo.openDatabase(databasePath));

  test('old data remains independent; groups, membership, IDs and backups persist', () async {
    final db = await databaseFactoryIo.openDatabase(databasePath);
    final old = MyList(title: 'Existing list', description: 'Existing description',
        items: [ListItem(title: 'Coffee', description: '250 g')]);
    final oldJson = old.toJson()..remove('groupId');
    await StoreRef<String, String>.main().record('workspace').put(db,
        jsonEncode({'schema': 1, 'theme': 'dark', 'language': 'en', 'lists': [oldJson]}));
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
    final backup = jsonDecode(utf8.decode(createBackup(repo).bytes)) as Map<String, dynamic>;
    expect(backup['schema'], 2);
    expect(backup['groups'], repo.groups.map((group) => group.toJson()).toList());
    expect((backup['lists'] as List).first['groupId'], shopping.id);

    expect(() => repo.moveListToGroup(existing, 'unknown'), throwsArgumentError);
    repo.moveListToGroup(existing, work.id);
    expect(repo.listsInGroup(shopping.id), isEmpty);
    expect(repo.listsInGroup(work.id).single.id, old.id);
    repo.moveListToGroup(existing, null);
    expect(repo.listsInGroup(null).length, 2);
    repo.moveListToGroup(existing, work.id);
    repo.removeGroup(repo.groups.last);
    expect(repo.listsInGroup(null).map((list) => list.id), [old.id, second.id]);
    expect(repo.lists.first.items.single.id, old.items.single.id);
    repo.groups.first.title = 'Renamed';
    await repo.save();
    await repo.close();

    repo = await open();
    expect(repo.groups.single.title, 'Renamed');
    expect(repo.listsInGroup(null).length, 2);
    expect(repo.lists.first.items.single.title, 'Coffee');
    await repo.close();
  });
}
'@

# No writes until every anchor has matched. Backups are outside the repository.
$testPath = Join-Path $root 'test\list_groups_test.dart'
if (Test-Path -LiteralPath $testPath) { throw 'test/list_groups_test.dart already exists. No files changed.' }
$backup = Join-Path ([IO.Path]::GetTempPath()) ('phils_lists_groups_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $backup | Out-Null
foreach ($key in $paths.Keys) {
    Copy-Item -LiteralPath (Join-Path $root $paths[$key]) -Destination $backup
}
$utf8 = New-Object System.Text.UTF8Encoding($false)
try {
    foreach ($key in $paths.Keys) {
        $output = $source[$key].Replace("`r`n", "`n")
        if ($original[$key].Contains("`r`n")) { $output = $output.Replace("`n", "`r`n") }
        [IO.File]::WriteAllText((Join-Path $root $paths[$key]), $output, $utf8)
    }
    New-Item -ItemType Directory -Path (Split-Path -Parent $testPath) -Force | Out-Null
    [IO.File]::WriteAllText($testPath, $groupTest, $utf8)
} catch {
    if (Test-Path -LiteralPath $testPath) { Remove-Item -LiteralPath $testPath -Force }
    foreach ($key in $paths.Keys) {
        Copy-Item -LiteralPath (Join-Path $backup ([IO.Path]::GetFileName($paths[$key]))) -Destination (Join-Path $root $paths[$key]) -Force
    }
    throw
}
Write-Host 'List Groups installed. Run dart format and flutter analyze next.' -ForegroundColor Green
Write-Host "Original files: $backup"
