part of '../main.dart';

class HomePage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<String> language;

  final LocalRepository repository;
  final ListGroup? group;
  final VoidCallback onDataChanged;
  final MyList? navigationList;
  final ListItem? navigationItem;
  final bool highlightGroup;

  const HomePage({
    super.key,
    required this.themeMode,
    required this.language,
    required this.repository,
    this.group,
    this.navigationList,
    this.navigationItem,
    this.highlightGroup = false,
    required this.onDataChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

enum _ListSortMode { defaultOrder, alphabetical, itemCount }

class _HomePageState extends State<HomePage> {
  Timer? _sortNoticeTimer;
  String _sortNoticeText = '';
  bool _sortNoticeVisible = false;

  void _showSortNotice(String message) {
    _sortNoticeTimer?.cancel();
    setState(() {
      _sortNoticeText = message;
      _sortNoticeVisible = true;
    });
    _sortNoticeTimer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() => _sortNoticeVisible = false);
    });
  }

  void _showListSortNotice() {
    final isGreek = greek(context);
    final label = switch (_listSortMode) {
      _ListSortMode.defaultOrder => isGreek ? 'Αρχική σειρά' : 'Added first',
      _ListSortMode.alphabetical =>
        isGreek ? 'Αλφαβητικά' : 'Alphabetical (A–Z)',
      _ListSortMode.itemCount => isGreek ? 'Πλήθος στοιχείων' : 'Item count',
    };
    _showSortNotice(
      isGreek ? 'Ταξινόμηση λιστών: $label' : 'Sorted lists by $label',
    );
  }

  void _showItemSortNotice(String listId) {
    final isGreek = greek(context);
    final alphabetical = _alphabeticalItemListIds.contains(listId);
    final label = alphabetical
        ? (isGreek ? 'Αλφαβητικά' : 'Alphabetical (A–Z)')
        : (isGreek ? 'Αρχική σειρά' : 'Added first');
    _showSortNotice(
      isGreek ? 'Ταξινόμηση στοιχείων: $label' : 'Sorted items by $label',
    );
  }

  Widget _buildSortNotice() {
    final colors = AppColors.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        excluding: !_sortNoticeVisible,
        child: AnimatedOpacity(
          opacity: _sortNoticeVisible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeInOut,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _sortNoticeText,
                  style: TextStyle(fontSize: 12, color: colors.ink),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final Set<String> _alphabeticalItemListIds = <String>{};

  void toggleItemSorting(String listId) {
    setState(() {
      if (!_alphabeticalItemListIds.remove(listId)) {
        _alphabeticalItemListIds.add(listId);
      }
    });
    _showItemSortNotice(listId);
  }

  _ListSortMode _listSortMode = _ListSortMode.defaultOrder;
  final ScrollController _scrollController = useSmoothWheel
      ? SmoothScrollController()
      : ScrollController();

  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  List<MyList> get lists => widget.repository.listsInGroup(widget.group?.id);
  List<ListGroup> get _groups => widget.repository.groups;

  final Set<String> _expandedListIds = <String>{};

  bool _searchVisible = false;
  // Retained search v2: controller is the single source of truth.
  String get _searchQuery => _searchController.text;
  bool _searchHadFocus = false;

  // ═════════════════════════════════════
  // SEARCH LOGIC
  // ═════════════════════════════════════

  ListSearch get currentSearch {
    return ListSearch.parse(_searchController.text);
  }

  // Root search spans every list; group pages retain their local scope.
  List<MyList> _searchScope(ListSearch search) {
    if (widget.group == null && search.isActive) {
      return widget.repository.lists;
    }
    return lists;
  }

  bool _containsEditableList(MyList list) =>
      widget.repository.lists.contains(list) &&
      (widget.group == null || list.groupId == widget.group!.id);

  List<MyList> get filteredLists {
    final search = currentSearch;
    final scope = _searchScope(search);
    final result = search.isActive
        ? scope.where((list) => search.matchesText(list.displayTitle)).toList()
        : List<MyList>.of(scope);

    if (_listSortMode == _ListSortMode.defaultOrder) return result;

    final originalIndex = <String, int>{
      for (int i = 0; i < scope.length; i++) scope[i].id: i,
    };
    result.sort((a, b) {
      final comparison = _listSortMode == _ListSortMode.alphabetical
          ? _compareNaturalTitles(a.title, b.title)
          : b.items.length.compareTo(a.items.length);
      return comparison != 0
          ? comparison
          : originalIndex[a.id]!.compareTo(originalIndex[b.id]!);
    });
    return result;
  }

  // Keep the search active while tapping or editing one of its results.
  final Object _searchResultTapGroup = Object();

  Widget _buildSearchResultCard(MyList list, Widget card) {
    String? groupTitle;
    if (widget.group == null &&
        currentSearch.isActive &&
        list.groupId != null) {
      for (final group in _groups) {
        if (group.id == list.groupId) {
          groupTitle = group.displayTitle;
          break;
        }
      }
    }
    final colors = AppColors.of(context);
    return TapRegion(
      groupId: _searchResultTapGroup,
      child: groupTitle == null
          ? card
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 5),
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder_outlined,
                        size: 15,
                        color: colors.muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          groupTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                card,
              ],
            ),
    );
  }

  void updateSearch(String value) {
    _navigationGeneration++;
    setState(() => _navigationBlink = false);
  }

  void clearSearch() {
    _searchController.clear();
    setState(() {});
  }

  // SHOW OR HIDE SEARCH

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_handleSearchFocusChange);
    if (widget.navigationList != null || widget.highlightGroup) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        if (widget.navigationList != null) {
          await _revealResult(widget.navigationList!, widget.navigationItem);
        } else {
          await _blinkResult();
        }
      });
    }
  }

  void _handleSearchFocusChange() {
    if (!mounted) return;
    final hasFocus = _searchFocusNode.hasFocus;
    final lostFocus = _searchHadFocus && !hasFocus;
    _searchHadFocus = hasFocus;
    if (lostFocus && _searchVisible) {
      _collapseSearch();
    }
  }

  void _collapseSearch() {
    if (!mounted || !_searchVisible) return;
    // Hide the field only. Keep its controller and the filtered results alive.
    _searchHadFocus = false;
    setState(() => _searchVisible = false);
    _searchFocusNode.unfocus();
  }

  void toggleSearch() {
    if (_searchVisible) {
      _collapseSearch();
      return;
    }
    _searchHadFocus = false;
    setState(() {
      _searchVisible = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _searchVisible) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  // ═════════════════════════════════════
  // LIST SELECTION
  // ═════════════════════════════════════

  void selectList(MyList list) {
    _searchFocusNode.unfocus();
    setState(() {
      if (!_expandedListIds.remove(list.id)) {
        _expandedListIds.add(list.id);
      }
    });
  }

  // OPEN SETTINGS

  Future<void> openSettings() async {
    _searchFocusNode.unfocus();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsPage(
          themeMode: widget.themeMode,
          language: widget.language,
          repository: widget.repository,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  // ═════════════════════════════════════
  // CREATE LIST
  // ═════════════════════════════════════

  String _groupText(String en, String el) => greek(context) ? el : en;

  List<MyList> _members(ListGroup group) =>
      widget.repository.listsInGroup(group.id);

  int _groupItemCount(ListGroup group) =>
      _members(group).fold<int>(0, (total, list) => total + list.items.length);

  List<ListGroup> _visibleGroups(ListSearch search) {
    if (widget.group != null) return <ListGroup>[];
    final result = _groups.where((group) {
      if (!search.isActive) return true;
      return search.matchesText(group.displayTitle);
    }).toList();
    if (_listSortMode != _ListSortMode.defaultOrder) {
      final positions = <String, int>{
        for (var i = 0; i < _groups.length; i++) _groups[i].id: i,
      };
      result.sort((a, b) {
        final order = _listSortMode == _ListSortMode.alphabetical
            ? _compareNaturalTitles(a.title, b.title)
            : _groupItemCount(b).compareTo(_groupItemCount(a));
        return order != 0
            ? order
            : positions[a.id]!.compareTo(positions[b.id]!);
      });
    }
    return result;
  }

  final GlobalKey _navigationListKey = GlobalKey();
  final GlobalKey _navigationItemKey = GlobalKey();
  String? _navigationListId;
  String? _navigationItemId;
  bool _navigationBlink = false;
  int _navigationGeneration = 0;

  Future<void> _blinkResult() async {
    if (!mounted) return;
    final generation = _navigationGeneration;
    setState(() => _navigationBlink = true);
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (mounted && generation == _navigationGeneration) {
      setState(() => _navigationBlink = false);
    }
  }

  Future<void> _navigateResult(MyList list, [ListItem? item]) async {
    if (!widget.repository.lists.contains(list)) return;
    if (list.groupId != widget.group?.id) {
      for (final group in _groups) {
        if (group.id == list.groupId) {
          await _openGroup(group, navigationList: list, navigationItem: item);
          return;
        }
      }
      return;
    }
    await _revealResult(list, item);
  }

  Future<void> _revealResult(MyList list, ListItem? item) async {
    if (!mounted || !lists.contains(list)) return;
    final generation = ++_navigationGeneration;
    bool active() =>
        mounted &&
        generation == _navigationGeneration &&
        !currentSearch.isActive;
    _searchFocusNode.unfocus();
    setState(() {
      _searchController.clear();
      _searchVisible = false;
      _navigationListId = list.id;
      _navigationItemId = item?.id;
      _navigationBlink = false;
      _expandedListIds.add(list.id);
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!active() || !_scrollController.hasClients) return;
    // The destination may not be built yet in the lazy ListView.
    // Walk the viewport from the start until the target card is mounted.
    _scrollController.jumpTo(0);
    await WidgetsBinding.instance.endOfFrame;
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (active() &&
        _scrollController.hasClients &&
        _navigationListKey.currentContext == null &&
        DateTime.now().isBefore(deadline)) {
      final position = _scrollController.position;
      final next = (position.pixels + position.viewportDimension * 0.8)
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if (next <= position.pixels) break;
      _scrollController.jumpTo(next);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!active()) return;
    await Future<void>.delayed(listFocusDuration);
    if (!active()) return;
    final target = item == null
        ? _navigationListKey.currentContext
        : _navigationItemKey.currentContext;
    if (target == null) {
      _showSortNotice(
        _groupText(
          'Result could not be located',
          'Δεν βρέθηκε η θέση του αποτελέσματος',
        ),
      );
      return;
    }
    await Scrollable.ensureVisible(
      target,
      alignment: 0.15,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    if (active()) await _blinkResult();
  }

  Future<void> _openGroup(
    ListGroup group, {
    MyList? navigationList,
    ListItem? navigationItem,
    bool highlightGroup = false,
  }) async {
    _searchFocusNode.unfocus();
    if (!_groups.contains(group)) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          themeMode: widget.themeMode,
          language: widget.language,
          repository: widget.repository,
          onDataChanged: widget.onDataChanged,
          group: group,
          navigationList: navigationList,
          navigationItem: navigationItem,
          highlightGroup: highlightGroup,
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
        _searchVisible = false;
      } else {
        group.title = title;
        group.description = description;
      }
    });
    widget.onDataChanged();
  }

  Future<void> _deleteGroup(ListGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_groupText('Delete group?', 'Διαγραφή ομάδας;')),
        content: Text(
          _groupText(
            'Delete "${group.title}"? Its lists will return to My Lists. No lists or items will be deleted.',
            'Διαγραφή «${group.title}»; Οι λίστες θα επιστρέψουν στην αρχική οθόνη. Καμία λίστα ή στοιχείο δεν θα διαγραφεί.',
          ),
        ),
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

  void _showListMovedNotice(MyList list) {
    var destinationTitle = _groupText('My Lists', 'Οι λίστες μου');
    for (final group in _groups) {
      if (group.id == list.groupId) {
        destinationTitle = group.displayTitle;
        break;
      }
    }
    _showSortNotice(
      _groupText(
        '${list.title} moved to $destinationTitle',
        '${list.title} μεταφέρθηκε στο «$destinationTitle»',
      ),
    );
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
              child: Text(
                _groupText('My Lists (no group)', 'Αρχική οθόνη (χωρίς ομάδα)'),
              ),
            ),
          for (final group in _groups)
            if (group.id != list.groupId)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, group.id),
                child: Text(group.displayTitle),
              ),
          if (_groups.isEmpty && list.groupId == null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _groupText(
                  'Create a group first.',
                  'Δημιουργήστε πρώτα μια ομάδα.',
                ),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'Cancel')),
          ),
        ],
      ),
    );
    if (!mounted || destination == null || !_containsEditableList(list)) return;
    setState(() {
      widget.repository.moveListToGroup(
        list,
        destination.isEmpty ? null : destination,
      );
    });
    widget.onDataChanged();
    _showListMovedNotice(list);
  }

  Future<void> _addExistingList() async {
    final group = widget.group;
    if (group == null) return;
    final candidates = widget.repository.lists
        .where((list) => list.groupId != group.id)
        .toList();
    final chosen = await showDialog<MyList>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(
          _groupText(
            'Move an existing list here',
            'Μεταφορά υπάρχουσας λίστας εδώ',
          ),
        ),
        children: [
          if (candidates.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _groupText(
                  'No other lists available.',
                  'Δεν υπάρχουν άλλες λίστες.',
                ),
              ),
            ),
          for (final list in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, list),
              child: Text(list.displayTitle),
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
      _searchVisible = false;
    });
    widget.onDataChanged();
    _showListMovedNotice(chosen);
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
            child: Text(
              isRoot
                  ? _groupText('New group', 'Νέα ομάδα')
                  : _groupText(
                      'Move an existing list here',
                      'Μεταφορά υπάρχουσας λίστας εδώ',
                    ),
            ),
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
                    Text(
                      group.displayTitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: colors.ink,
                      ),
                    ),
                    if (group.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        group.description,
                        style: TextStyle(fontSize: 12, color: colors.muted),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      countLabel,
                      style: TextStyle(fontSize: 12, color: colors.muted),
                    ),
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
                  PopupMenuItem(
                    value: 0,
                    child: Text(_groupText('Edit group', 'Επεξεργασία ομάδας')),
                  ),
                  PopupMenuItem(
                    value: 1,
                    child: Text(_groupText('Delete group', 'Διαγραφή ομάδας')),
                  ),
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
    _searchFocusNode.unfocus();

    final result = await showInputDialog(
      title: 'New list',
      hint: 'Enter list name',
      action: 'Create',
    );

    if (!mounted || result == null) return;

    final name = result['title'] ?? '';
    final description = result['description'] ?? '';

    if (validateListName(name) != null) return;

    setState(() {
      widget.repository.lists.add(
        MyList(
          groupId: widget.group?.id,
          title: name.trim(),
          description: description.trim(),
        ),
      );
      _searchVisible = false;
    });

    widget.onDataChanged();
  }

  // ═════════════════════════════════════
  // RESERVED LIST NAME VALIDATION
  // ═════════════════════════════════════

  String? validateListName(String? value) {
    final name = (value ?? '').trim().toLowerCase();

    if (name.isEmpty) {
      return 'Enter a list name';
    }

    return null;
  }

  // ═════════════════════════════════════
  // RENAME DIALOG
  // ═════════════════════════════════════

  Future<Map<String, String>?> showInputDialog({
    required String title,
    required String hint,
    required String action,
    String initialValue = '',
    String initialDescription = '',
  }) {
    final formKey = GlobalKey<FormState>();

    String value = initialValue;
    String description = initialDescription;

    return showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        void submit() {
          if (formKey.currentState?.validate() != true) {
            return;
          }

          Navigator.pop(dialogContext, {
            'title': value.trim(),
            'description': description.trim(),
          });
        }

        return AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: initialValue,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: maxTitleLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(hintText: hint, errorMaxLines: 3),
                  onChanged: (text) {
                    value = text;
                  },
                  validator: validateListName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: initialDescription,
                  minLines: 2,
                  maxLines: 8,
                  maxLength: maxDescriptionLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    labelText: greek(dialogContext)
                        ? 'Περιγραφή (προαιρετικό)'
                        : 'Description (optional)',
                    hintText: greek(dialogContext)
                        ? 'Προσθέστε μια περιγραφή'
                        : 'Add a description',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (text) {
                    description = text;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(greek(dialogContext) ? 'Ακύρωση' : 'Cancel'),
            ),
            FilledButton(onPressed: submit, child: Text(action)),
          ],
        );
      },
    );
  }

  // RENAME LIST

  Future<void> renameList(MyList list) async {
    final result = await showInputDialog(
      title: 'Edit list',
      hint: 'Enter list name',
      action: 'Save',
      initialValue: list.title,
      initialDescription: list.description,
    );

    if (!mounted || result == null || !_containsEditableList(list)) {
      return;
    }

    final name = result['title'] ?? '';
    final description = result['description'] ?? '';

    if (validateListName(name) != null) return;

    setState(() {
      list.title = name.trim();
      list.description = description.trim();
    });

    widget.onDataChanged();
  }

  // ═════════════════════════════════════
  // DELETE LIST
  // ═════════════════════════════════════

  Future<void> deleteList(MyList list) async {
    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        final colors = AppColors.of(dialogContext);

        return AlertDialog(
          title: const Text('Delete list?'),

          content: Text('Delete "${list.title}" and all its items?'),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('Cancel'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.danger,
                foregroundColor: colors.background,
              ),

              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      widget.repository.lists.removeWhere((item) => item.id == list.id);
      _expandedListIds.remove(list.id);
    });
    widget.onDataChanged();
  }

  // ═════════════════════════════════════
  // ITEM EDITOR DIALOG
  // ═════════════════════════════════════

  Future<ListItem?> showItemDialog({ListItem? item}) {
    final formKey = GlobalKey<FormState>();

    String title = item?.title ?? '';
    String description = item?.description ?? '';

    final bool editing = item != null;

    return showDialog<ListItem>(
      context: context,

      builder: (dialogContext) {
        final colors = AppColors.of(dialogContext);

        void submit() {
          if (formKey.currentState?.validate() != true) {
            return;
          }

          Navigator.pop(
            dialogContext,

            ListItem(
              id: item?.id,
              title: title.trim(),
              description: description.trim(),
            ),
          );
        }

        return AlertDialog(
          title: Text(editing ? 'Edit item' : 'Add item'),

          scrollable: true,

          content: Form(
            key: formKey,

            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // ITEM TITLE

                Text(
                  'Title',

                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  initialValue: title,
                  autofocus: true,

                  maxLength: maxItemTitleLength,
                  minLines: 1,
                  maxLines: 4,

                  maxLengthEnforcement: MaxLengthEnforcement.enforced,

                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,

                  decoration: const InputDecoration(hintText: 'Item title'),

                  onChanged: (value) {
                    title = value;
                  },

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a title';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // ITEM DESCRIPTION
                Text(
                  'Description',

                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  initialValue: description,

                  maxLength: maxItemDescriptionLength,
                  minLines: 1,
                  maxLines: 8,

                  maxLengthEnforcement: MaxLengthEnforcement.enforced,

                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,

                  decoration: const InputDecoration(
                    hintText: 'Optional description',
                  ),

                  style: const TextStyle(fontSize: 13),

                  onChanged: (value) {
                    description = value;
                  },
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },

              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: submit,

              child: Text(editing ? 'Save' : 'Add'),
            ),
          ],
        );
      },
    );
  }

  // ADD ITEM

  Future<void> addItem(MyList list) async {
    final result = await showItemDialog();

    if (!mounted || result == null || !_containsEditableList(list)) {
      return;
    }

    setState(() {
      list.items.add(result);
    });
    widget.onDataChanged();
  }

  // EDIT ITEM

  Future<void> editItem(MyList list, int index) async {
    if (index < 0 || index >= list.items.length) {
      return;
    }

    final item = list.items[index];

    final result = await showItemDialog(item: item);

    if (!mounted ||
        result == null ||
        !_containsEditableList(list) ||
        !list.items.contains(item)) {
      return;
    }

    setState(() {
      item.title = result.title;
      item.description = result.description;
    });
    widget.onDataChanged();
  }

  // REMOVE ITEM

  void removeItem(MyList list, int index) {
    if (!_containsEditableList(list) ||
        index < 0 ||
        index >= list.items.length) {
      return;
    }

    setState(() {
      list.items.removeAt(index);
    });
    widget.onDataChanged();
  }

  // ═════════════════════════════════════
  // DISPOSE CONTROLLERS
  // ═════════════════════════════════════

  @override
  void dispose() {
    _sortNoticeTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.removeListener(_handleSearchFocusChange);
    _searchFocusNode.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  // ═════════════════════════════════════
  // FIXED SIZE SEARCH FIELD
  // ═════════════════════════════════════

  Widget buildSearchField(BuildContext context, {double width = searchWidth}) {
    final colors = AppColors.of(context);

    return SizedBox(
      width: width,
      height: searchHeight,

      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,

        maxLines: 1,
        minLines: 1,
        expands: false,

        textAlignVertical: TextAlignVertical.center,
        textInputAction: TextInputAction.search,

        onChanged: updateSearch,

        onSubmitted: (_) => _collapseSearch(),

        style: TextStyle(
          fontSize: kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
              ? 16
              : 12,
          color: colors.ink,
        ),

        decoration: InputDecoration(
          constraints: BoxConstraints.tightFor(
            width: width,
            height: searchHeight,
          ),

          hintText: greek(context) ? 'Αναζήτηση' : 'Search',

          hintStyle: TextStyle(
            fontSize: kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
                ? 16
                : 12,
            color: colors.muted,
          ),

          filled: true,
          fillColor: colors.card,
          isDense: true,
          contentPadding: EdgeInsets.zero,

          prefixIcon: Icon(
            Icons.search_rounded,
            size: 18 * buttonScale,
            color: colors.muted,
          ),

          prefixIconConstraints: BoxConstraints.tightFor(
            width: 30 * buttonScale,
            height: searchHeight,
          ),

          // Always reserve the clear button space.
          suffixIcon: Visibility(
            visible: _searchQuery.isNotEmpty,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,

            child: IconButton(
              tooltip: 'Clear search',

              icon: Icon(
                Icons.close_rounded,
                size: 16 * buttonScale,
                color: colors.muted,
              ),

              padding: EdgeInsets.zero,

              onPressed: clearSearch,
            ),
          ),

          suffixIconConstraints: BoxConstraints.tightFor(
            width: 28 * buttonScale,
            height: searchHeight,
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12 * buttonScale),

            borderSide: BorderSide(color: colors.border, width: 1),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12 * buttonScale),

            borderSide: BorderSide(color: colors.selectedBorder, width: 1),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // MY LISTS HEADER
  // ═════════════════════════════════════

  Widget buildListSortButton() {
    final colors = AppColors.of(context);
    final isGreek = greek(context);

    final icon = switch (_listSortMode) {
      _ListSortMode.defaultOrder => Icons.sort_rounded,
      _ListSortMode.alphabetical => Icons.sort_by_alpha_rounded,
      _ListSortMode.itemCount => Icons.format_list_numbered_rounded,
    };

    final tooltip = switch (_listSortMode) {
      _ListSortMode.defaultOrder => isGreek ? 'Αρχική σειρά' : 'Added first',
      _ListSortMode.alphabetical => isGreek ? 'Αλφαβητικά' : 'Alphabetical',
      _ListSortMode.itemCount => isGreek ? 'Πλήθος στοιχείων' : 'By item count',
    };

    return ActionButton(
      icon: icon,
      tooltip: tooltip,
      color: colors.ink,
      backgroundColor: colors.softGrey,
      size: 40,

      onPressed: () {
        setState(() {
          _listSortMode = switch (_listSortMode) {
            _ListSortMode.defaultOrder => _ListSortMode.alphabetical,
            _ListSortMode.alphabetical => _ListSortMode.itemCount,
            _ListSortMode.itemCount => _ListSortMode.defaultOrder,
          };
        });
        _showListSortNotice();
      },
    );
  }

  // Results are independent rows, never expanded parent list cards.
  List<Widget Function()> _unifiedRows(ListSearch search) {
    final colors = AppColors.of(context);
    final groups = widget.group == null ? _groups : <ListGroup>[];
    final scope = _searchScope(search);
    final groupRows = <Widget Function()>[];
    final listRows = <Widget Function()>[];
    final itemRows = <Widget Function()>[];
    final descriptionRows = <Widget Function()>[];

    final groupNames = {
      for (final group in _groups) group.id: group.displayTitle,
    };
    String path(MyList list) {
      final name = groupNames[list.groupId];
      return name == null ? list.displayTitle : '$name / ${list.displayTitle}';
    }

    Widget Function() row(
      String title,
      String subtitle,
      String location,
      IconData icon, {
      VoidCallback? onTap,
      required VoidCallback onNavigate,
    }) {
      return () => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TapRegion(
          groupId: _searchResultTapGroup,
          child: Material(
            color: colors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: colors.border),
            ),
            child: ListTile(
              leading: Icon(icon, color: colors.muted),
              title: _searchResultText(title, search),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (subtitle.isNotEmpty) _searchResultText(subtitle, search),
                  if (location.isNotEmpty)
                    Text(
                      location,
                      style: TextStyle(fontSize: 11, color: colors.muted),
                    ),
                ],
              ),
              trailing: IconButton(
                tooltip: _groupText('Go to result', 'Μετάβαση στο αποτέλεσμα'),
                icon: Icon(Icons.arrow_forward_rounded, color: colors.ink),
                onPressed: onNavigate,
              ),
              onTap: onTap,
            ),
          ),
        ),
      );
    }

    for (final group in groups) {
      if (search.matchesText(group.displayTitle)) {
        groupRows.add(
          row(
            group.displayTitle,
            group.description,
            '',
            Icons.folder_outlined,
            onTap: () => _openGroup(group),
            onNavigate: () => _openGroup(group, highlightGroup: true),
          ),
        );
      } else if (search.matchesText(group.description)) {
        descriptionRows.add(
          row(
            group.displayTitle,
            group.description,
            '',
            Icons.folder_outlined,
            onTap: () => _openGroup(group),
            onNavigate: () => _openGroup(group, highlightGroup: true),
          ),
        );
      }
    }
    for (final list in scope) {
      if (search.matchesText(list.displayTitle)) {
        listRows.add(
          row(
            list.displayTitle,
            list.description,
            path(list),
            Icons.list_alt_rounded,
            onTap: () => renameList(list),
            onNavigate: () => _navigateResult(list),
          ),
        );
      } else if (search.matchesText(list.description)) {
        descriptionRows.add(
          row(
            list.displayTitle,
            list.description,
            path(list),
            Icons.list_alt_rounded,
            onTap: () => renameList(list),
            onNavigate: () => _navigateResult(list),
          ),
        );
      }
      for (final item in list.items) {
        final titleMatch = search.matchesText(item.title);
        if (!titleMatch && !search.matchesText(item.description)) continue;
        final result = row(
          item.title,
          item.description,
          path(list),
          Icons.notes_rounded,
          onTap: () => editItem(list, list.items.indexOf(item)),
          onNavigate: () => _navigateResult(list, item),
        );
        (titleMatch ? itemRows : descriptionRows).add(result);
      }
    }
    final rows = <Widget Function()>[];
    void section(String en, String el, List<Widget Function()> results) {
      if (results.isEmpty) return;
      rows.add(
        () => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            '${_groupText(en, el)} (${results.length})',
            style: TextStyle(fontWeight: FontWeight.w600, color: colors.ink),
          ),
        ),
      );
      rows.addAll(results);
    }

    section('Groups', 'Ομάδες', groupRows);
    section('Lists', 'Λίστες', listRows);
    section('Items', 'Στοιχεία', itemRows);
    section('Descriptions', 'Περιγραφές', descriptionRows);
    return rows;
  }

  Widget _searchResultText(String value, ListSearch search) {
    final colors = AppColors.of(context);
    final matches = RegExp(
      RegExp.escape(search.term),
      caseSensitive: false,
    ).allMatches(value);
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in matches) {
      spans.add(TextSpan(text: value.substring(start, match.start)));
      spans.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(
            backgroundColor: colors.searchHighlight,
            color: colors.ink,
          ),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: value.substring(start)));
    return Text.rich(TextSpan(children: spans));
  }

  Widget _buildUnifiedSearch(ListSearch search) {
    final rows = _unifiedRows(search);
    if (rows.isEmpty) return const SearchEmptyState();
    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: isDesktop,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, homeListBottomPadding),
        itemCount: rows.length,
        itemBuilder: (_, index) => rows[index](),
      ),
    );
  }

  String _listGroupCountLabel(List<MyList> visibleLists, ListSearch search) {
    final isGreek = greek(context);
    final listCount = _searchScope(search).length;
    final listWord = isGreek
        ? (listCount == 1 ? 'λίστα' : 'λίστες')
        : (listCount == 1 ? 'list' : 'lists');
    final listLabel = search.isActive
        ? '${visibleLists.length}/${listCount} $listWord'
        : '$listCount $listWord';
    if (widget.group != null) return listLabel;

    final groupCount = _groups.length;
    final groupWord = isGreek
        ? (groupCount == 1 ? 'ομάδα' : 'ομάδες')
        : (groupCount == 1 ? 'group' : 'groups');
    final groupLabel = search.isActive
        ? '${_visibleGroups(search).length}/$groupCount $groupWord'
        : '$groupCount $groupWord';
    return '$listLabel · $groupLabel';
  }

  Widget buildListsHeader(List<MyList> visibleLists, ListSearch search) {
    final colors = AppColors.of(context);
    // Leave room for the sort button and title on narrow mobile screens.
    final sortSearchWidth =
        (MediaQuery.sizeOf(context).width - 40 - searchHeight - 16 - 80)
            .clamp(searchHeight, searchWidth)
            .toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,

        children: [
          // MY LISTS TITLE AND COUNT

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  widget.group == null
                      ? tr(context, 'My Lists')
                      : '${tr(context, 'My Lists')} - ${widget.group!.displayTitle}',
                  maxLines: widget.group == null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                    color: colors.ink,
                  ),
                ),

                const SizedBox(height: 1),

                Text(
                  search.isActive
                      ? _groupText('Search results', 'Αποτελέσματα αναζήτησης')
                      : _listGroupCountLabel(visibleLists, search),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: colors.muted),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),
          TapRegion(
            groupId: _searchResultTapGroup,
            child: buildListSortButton(),
          ),
          const SizedBox(width: 8),

          // ANIMATED SEARCH CONTROL
          TapRegion(
            onTapOutside: (_) => _collapseSearch(),

            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _searchVisible ? 1.0 : 0.0),

              duration: searchAnimationDuration,
              curve: searchAnimationCurve,

              builder: (context, progress, child) {
                final width =
                    searchHeight + (sortSearchWidth - searchHeight) * progress;

                final fieldOpacity = const Interval(
                  0.15,
                  0.85,
                  curve: Curves.easeInOut,
                ).transform(progress);

                return SizedBox(
                  width: width,
                  height: searchHeight,

                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12 * buttonScale),

                    child: Stack(
                      alignment: Alignment.centerRight,

                      children: [
                        // SEARCH BUTTON

                        Positioned(
                          right: 0,
                          top: 0,

                          child: IgnorePointer(
                            ignoring: _searchVisible,

                            child: ExcludeSemantics(
                              excluding: _searchVisible,

                              child: Opacity(
                                opacity: 1.0 - fieldOpacity,

                                child: ActionButton(
                                  icon: Icons.search_rounded,
                                  tooltip: greek(context)
                                      ? 'Αναζήτηση'
                                      : 'Search',

                                  color: colors.ink,
                                  backgroundColor: currentSearch.isActive
                                      ? colors.searchHighlight
                                      : colors.softGrey,
                                  size: 40,
                                  onPressed: toggleSearch,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // SEARCH FIELD
                        Positioned(
                          right: 0,
                          top: 0,
                          width: sortSearchWidth,
                          height: searchHeight,

                          child: IgnorePointer(
                            ignoring: !_searchVisible,

                            child: ExcludeFocus(
                              excluding: !_searchVisible,

                              child: ExcludeSemantics(
                                excluding: !_searchVisible,

                                child: Opacity(
                                  opacity: fieldOpacity,
                                  child: child,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },

              child: buildSearchField(context, width: sortSearchWidth),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════
  // MAIN INTERFACE
  // ═════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (widget.group == null) return _buildHomePage(context);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _groupSwipeDistance = 0,
      onHorizontalDragUpdate: (details) =>
          _groupSwipeDistance += details.delta.dx,
      onHorizontalDragEnd: (details) {
        if (_groupSwipeDistance > 75 ||
            (_groupSwipeDistance > 25 &&
                (details.primaryVelocity ?? 0) > 500)) {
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
    final visibleLists = search.isActive ? <MyList>[] : filteredLists;
    // Group layout update: list-only search results.
    final visibleGroups = search.isActive
        ? <ListGroup>[]
        : _visibleGroups(search);

    return Scaffold(
      backgroundColor: colors.background,

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // APPLICATION HEADER

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),

              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          appName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.group == null ? 28 : 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                            color: colors.ink,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          widget.group == null
                              ? tr(context, 'Keep everything organized.')
                              : widget.group!.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,

                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ],
                    ),
                  ),

                  ActionButton(
                    icon: widget.group == null
                        ? Icons.settings_outlined
                        : Icons.arrow_back_rounded,
                    tooltip: widget.group == null
                        ? tr(context, 'Settings')
                        : tr(context, 'Back'),
                    color: colors.ink,
                    backgroundColor: colors.softGrey,
                    size: 44,
                    onPressed: widget.group == null
                        ? openSettings
                        : () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(),
            ),

            // MY LISTS HEADER AND SEARCH
            _NavigationFlash(
              active:
                  widget.highlightGroup &&
                  _navigationListId == null &&
                  _navigationBlink,
              child: buildListsHeader(visibleLists, search),
            ),
            StorageErrorBanner(repository: widget.repository),

            // SCROLLABLE LIST AREA
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: search.isActive
                        ? _buildUnifiedSearch(search)
                        : visibleLists.isEmpty && visibleGroups.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 90),
                            child: isMobile
                                ? LayoutBuilder(
                                    builder: (context, constraints) {
                                      return SingleChildScrollView(
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child:
                                              lists.isEmpty &&
                                                  (widget.group != null ||
                                                      _groups.isEmpty)
                                              ? const EmptyState()
                                              : const SearchEmptyState(),
                                        ),
                                      );
                                    },
                                  )
                                : lists.isEmpty &&
                                      (widget.group != null || _groups.isEmpty)
                                ? const EmptyState()
                                : const SearchEmptyState(),
                          )
                        : Scrollbar(
                            controller: _scrollController,
                            thumbVisibility: isDesktop,
                            interactive: true,

                            child: ListView.builder(
                              controller: _scrollController,

                              padding: const EdgeInsets.fromLTRB(
                                18,
                                8,
                                18,
                                homeListBottomPadding,
                              ),

                              itemCount:
                                  visibleGroups.length + visibleLists.length,

                              // Preserve card identity when filtering.
                              findChildIndexCallback: (key) {
                                if (key is ValueKey<String>) {
                                  if (key.value.startsWith('group:')) {
                                    final index = visibleGroups.indexWhere(
                                      (group) =>
                                          'group:${group.id}' == key.value,
                                    );
                                    return index == -1 ? null : index;
                                  }
                                  final index = visibleLists.indexWhere(
                                    (list) => list.id == key.value,
                                  );
                                  return index == -1
                                      ? null
                                      : visibleGroups.length + index;
                                }
                                return null;
                              },

                              itemBuilder: (context, index) {
                                if (index < visibleGroups.length) {
                                  final group = visibleGroups[index];
                                  return Padding(
                                    key: ValueKey<String>('group:${group.id}'),
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: TapRegion(
                                      groupId: _searchResultTapGroup,
                                      child: _buildGroupCard(group),
                                    ),
                                  );
                                }
                                final list =
                                    visibleLists[index - visibleGroups.length];

                                return Padding(
                                  key: ValueKey<String>(list.id),
                                  padding: const EdgeInsets.only(bottom: 16),

                                  child: _buildSearchResultCard(
                                    list,
                                    ListCard(
                                      list: list,
                                      navigationHeaderKey:
                                          _navigationListId == list.id
                                          ? _navigationListKey
                                          : null,
                                      navigationItemKey:
                                          _navigationListId == list.id
                                          ? _navigationItemKey
                                          : null,
                                      navigationItemId:
                                          _navigationListId == list.id
                                          ? _navigationItemId
                                          : null,
                                      navigationBlink:
                                          _navigationListId == list.id &&
                                          _navigationBlink,
                                      sortItemsAlphabetically:
                                          _alphabeticalItemListIds.contains(
                                            list.id,
                                          ),
                                      onToggleItemSorting: () =>
                                          toggleItemSorting(list.id),
                                      selected: _expandedListIds.contains(
                                        list.id,
                                      ),
                                      search: search,
                                      onSelect: () => selectList(list),
                                      onRename: () => renameList(list),
                                      onAddItem: () => addItem(list),
                                      onDeleteList: () => deleteList(list),
                                      onMoveList: () => _moveList(list),
                                      onEditItem: (index) =>
                                          editItem(list, index),
                                      onRemoveItem: (index) =>
                                          removeItem(list, index),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),

                  // FLOATING ADD LIST BUTTON
                  Positioned(
                    left: 18,
                    right: 90,
                    bottom: bottomToolbarMargin,
                    child: _buildSortNotice(),
                  ),

                  Positioned(
                    right: 20,
                    bottom: bottomToolbarMargin,

                    child: ActionButton(
                      icon: Icons.add_rounded,
                      tooltip: tr(context, 'Add'),
                      color: colors.background,
                      backgroundColor: colors.ink,
                      size: 50,
                      onPressed: _openAddMenu,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Shared natural ordering for list titles and item titles.
// Greek/English case-insensitive, Greek accent folding, natural digit runs,
// and deterministic Unicode scalar ordering for every remaining character.
List<int> _naturalTitleKey(String title) {
  const greekFold = <int, int>{
    0x03AC: 0x03B1, // alpha with tonos
    0x03AD: 0x03B5,
    0x03AE: 0x03B7,
    0x03AF: 0x03B9,
    0x03CC: 0x03BF,
    0x03CD: 0x03C5,
    0x03CE: 0x03C9,
    0x03CA: 0x03B9, // diaeresis
    0x03CB: 0x03C5,
    0x0390: 0x03B9,
    0x03B0: 0x03C5,
    0x03C2: 0x03C3, // final sigma
  };
  const greekCombining = <int>{0x0300, 0x0301, 0x0308, 0x0342, 0x0344};
  final key = <int>[];
  for (final rune in title.toLowerCase().runes) {
    if (greekCombining.contains(rune) &&
        key.isNotEmpty &&
        key.last >= 0x03B1 &&
        key.last <= 0x03C9) {
      continue;
    }
    key.add(greekFold[rune] ?? rune);
  }
  return key;
}

bool _isTitleDigit(int value) => value >= 0x30 && value <= 0x39;

int _compareNaturalTitles(String left, String right) {
  final a = _naturalTitleKey(left);
  final b = _naturalTitleKey(right);
  var i = 0;
  var j = 0;
  while (i < a.length && j < b.length) {
    if (_isTitleDigit(a[i]) && _isTitleDigit(b[j])) {
      var endA = i;
      var endB = j;
      while (endA < a.length && _isTitleDigit(a[endA])) {
        endA++;
      }
      while (endB < b.length && _isTitleDigit(b[endB])) {
        endB++;
      }
      // Compare digit runs without integer conversion or overflow.
      var startA = i;
      var startB = j;
      while (startA < endA && a[startA] == 0x30) {
        startA++;
      }
      while (startB < endB && b[startB] == 0x30) {
        startB++;
      }
      final lengthOrder = (endA - startA).compareTo(endB - startB);
      if (lengthOrder != 0) return lengthOrder;
      for (var k = 0; k < endA - startA; k++) {
        final order = a[startA + k].compareTo(b[startB + k]);
        if (order != 0) return order;
      }
      i = endA;
      j = endB;
    } else {
      final order = a[i].compareTo(b[j]);
      if (order != 0) return order;
      i++;
      j++;
    }
  }
  return (a.length - i).compareTo(b.length - j);
}
