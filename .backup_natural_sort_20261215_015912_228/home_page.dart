part of '../main.dart';

class HomePage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<String> language;

  final LocalRepository repository;
  final VoidCallback onDataChanged;

  const HomePage({
    super.key,
    required this.themeMode,
    required this.language,
    required this.repository,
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
  final ScrollController _scrollController = isDesktop
      ? SmoothScrollController()
      : ScrollController();

  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  final Object _selectionGroup = Object();

  List<MyList> get lists => widget.repository.lists;

  String? _selectedListId;

  bool _searchVisible = false;
  String _searchQuery = '';

  // ═════════════════════════════════════
  // SEARCH LOGIC
  // ═════════════════════════════════════

  ListSearch get currentSearch {
    return ListSearch.parse(_searchVisible ? _searchQuery : '');
  }

  List<MyList> get filteredLists {
    final search = currentSearch;
    final result = search.isActive
        ? lists.where(search.matchesList).toList()
        : List<MyList>.of(lists);

    if (_listSortMode == _ListSortMode.defaultOrder) return result;

    final originalIndex = <String, int>{
      for (int i = 0; i < lists.length; i++) lists[i].id: i,
    };

    result.sort((a, b) {
      final comparison = _listSortMode == _ListSortMode.alphabetical
          ? a.title.toLowerCase().compareTo(b.title.toLowerCase())
          : b.items.length.compareTo(a.items.length);

      return comparison != 0
          ? comparison
          : originalIndex[a.id]!.compareTo(originalIndex[b.id]!);
    });

    return result;
  }

  void updateSearch(String value) {
    setState(() {
      _searchQuery = value;
      _selectedListId = null;
    });
  }

  void clearSearch() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _selectedListId = null;
    });
  }

  // SHOW OR HIDE SEARCH

  void toggleSearch() {
    if (_searchVisible) {
      _searchFocusNode.unfocus();
      _searchController.clear();

      setState(() {
        _searchVisible = false;
        _searchQuery = '';
        _selectedListId = null;
      });
    } else {
      setState(() {
        _searchVisible = true;
        _selectedListId = null;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchVisible) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  // ═════════════════════════════════════
  // LIST SELECTION
  // ═════════════════════════════════════

  void selectList(MyList list) {
    _searchFocusNode.unfocus();

    if (_selectedListId == list.id) return;

    setState(() {
      _selectedListId = list.id;
    });
  }

  void clearSelection() {
    if (_selectedListId == null) return;

    setState(() {
      _selectedListId = null;
    });
  }

  // OPEN SETTINGS

  void openSettings() {
    _searchFocusNode.unfocus();
    clearSelection();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsPage(
          themeMode: widget.themeMode,
          language: widget.language,
          repository: widget.repository,
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // CREATE LIST
  // ═════════════════════════════════════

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

    _searchController.clear();

    setState(() {
      lists.add(MyList(title: name.trim(), description: description.trim()));

      _selectedListId = null;
      _searchQuery = '';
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

    for (final prefix in reservedPrefixes) {
      if (name.startsWith(prefix)) {
        return '"$prefix" is reserved for search';
      }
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
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],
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
                  maxLines: 3,
                  maxLength: 120,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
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
                  onFieldSubmitted: (_) => submit(),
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

    if (!mounted || result == null || !lists.contains(list)) {
      return;
    }

    final name = result['title'] ?? '';
    final description = result['description'] ?? '';

    if (validateListName(name) != null) return;

    setState(() {
      list.title = name.trim();
      list.description = description.trim();

      if (!currentSearch.matchesList(list)) {
        _selectedListId = null;
      }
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
      lists.removeWhere((item) => item.id == list.id);

      _selectedListId = null;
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
                  maxLines: 1,

                  maxLengthEnforcement: MaxLengthEnforcement.enforced,

                  textInputAction: TextInputAction.next,

                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],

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
                  maxLines: 1,

                  maxLengthEnforcement: MaxLengthEnforcement.enforced,

                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,

                  inputFormatters: [
                    FilteringTextInputFormatter.singleLineFormatter,
                  ],

                  decoration: const InputDecoration(
                    hintText: 'Optional description',
                  ),

                  style: const TextStyle(fontSize: 13),

                  onChanged: (value) {
                    description = value;
                  },

                  onFieldSubmitted: (_) => submit(),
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

    if (!mounted || result == null || !lists.contains(list)) {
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
        !lists.contains(list) ||
        !list.items.contains(item)) {
      return;
    }

    setState(() {
      item.title = result.title;
      item.description = result.description;

      if (!currentSearch.matchesList(list)) {
        _selectedListId = null;
      }
    });
    widget.onDataChanged();
  }

  // REMOVE ITEM

  void removeItem(MyList list, int index) {
    if (!lists.contains(list) || index < 0 || index >= list.items.length) {
      return;
    }

    setState(() {
      list.items.removeAt(index);

      if (!currentSearch.matchesList(list)) {
        _selectedListId = null;
      }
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

        onTap: clearSelection,
        onChanged: updateSearch,

        onSubmitted: (_) {
          _searchFocusNode.unfocus();
        },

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

          hintText: 'Search lists',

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

          _selectedListId = null;
        });
        _showListSortNotice();
      },
    );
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
                  'My Lists',
                  maxLines: 1,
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
                      ? '${visibleLists.length} '
                            'of ${lists.length} lists'
                      : '${lists.length} '
                            '${lists.length == 1 ? 'list' : 'lists'}',

                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(fontSize: 11, color: colors.muted),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),
          buildListSortButton(),
          const SizedBox(width: 8),

          // ANIMATED SEARCH CONTROL
          TapRegion(
            onTapOutside: (_) {
              if (_searchVisible) {
                toggleSearch();
              }
            },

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
                                  tooltip: 'Search lists and items',

                                  color: colors.ink,
                                  backgroundColor: colors.softGrey,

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
    final colors = AppColors.of(context);
    final search = currentSearch;
    final visibleLists = filteredLists;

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

                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                            color: colors.ink,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          'Keep everything organized.',

                          style: TextStyle(fontSize: 12, color: colors.muted),
                        ),
                      ],
                    ),
                  ),

                  ActionButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    color: colors.ink,
                    backgroundColor: colors.softGrey,
                    size: 44,
                    onPressed: openSettings,
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(),
            ),

            // MY LISTS HEADER AND SEARCH
            buildListsHeader(visibleLists, search),
            StorageErrorBanner(repository: widget.repository),

            // SCROLLABLE LIST AREA
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: visibleLists.isEmpty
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
                                          child: lists.isEmpty
                                              ? const EmptyState()
                                              : SearchEmptyState(
                                                  mode: search.mode,
                                                ),
                                        ),
                                      );
                                    },
                                  )
                                : lists.isEmpty
                                ? const EmptyState()
                                : SearchEmptyState(mode: search.mode),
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

                              itemCount: visibleLists.length,

                              // Preserve card identity when filtering.
                              findChildIndexCallback: (key) {
                                if (key is ValueKey<String>) {
                                  final index = visibleLists.indexWhere(
                                    (list) => list.id == key.value,
                                  );
                                  return index == -1 ? null : index;
                                }
                                return null;
                              },

                              itemBuilder: (context, index) {
                                final list = visibleLists[index];

                                return Padding(
                                  key: ValueKey<String>(list.id),
                                  padding: const EdgeInsets.only(bottom: 16),

                                  child: TapRegion(
                                    groupId: _selectionGroup,

                                    child: ListCard(
                                      list: list,
                                      sortItemsAlphabetically:
                                          _alphabeticalItemListIds.contains(
                                            list.id,
                                          ),
                                      onToggleItemSorting: () =>
                                          toggleItemSorting(list.id),
                                      selected: _selectedListId == list.id,
                                      search: search,
                                      onSelect: () => selectList(list),
                                      onRename: () => renameList(list),
                                      onAddItem: () => addItem(list),
                                      onDeleteList: () => deleteList(list),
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

                    child: TapRegion(
                      groupId: _selectionGroup,
                      onTapOutside: (_) => clearSelection(),

                      child: ActionButton(
                        icon: Icons.add_rounded,
                        tooltip: 'New list',
                        color: colors.background,
                        backgroundColor: colors.ink,
                        size: 50,
                        onPressed: addList,
                      ),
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
