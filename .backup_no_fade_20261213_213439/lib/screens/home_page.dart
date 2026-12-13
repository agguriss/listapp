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

class _HomePageState extends State<HomePage> {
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

    if (!search.isActive) return lists;

    return lists.where(search.matchesList).toList();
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
          if (formKey.currentState?.validate() != true) return;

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
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(hintText: hint),
                  onChanged: (text) => value = text,
                  validator: validateListName,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  initialValue: initialDescription,
                  minLines: 2,
                  maxLines: 3,
                  maxLength: 120,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: greek(dialogContext)
                        ? 'Περιγραφή (προαιρετικό)'
                        : 'Description (optional)',
                    hintText: greek(dialogContext)
                        ? 'Προσθέστε περιγραφή'
                        : 'Add description',
                    alignLabelWithHint: true,
                  ),
                  onChanged: (text) => description = text,
                ),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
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

        style: TextStyle(fontSize: 12, color: colors.ink),

        decoration: InputDecoration(
          constraints: BoxConstraints.tightFor(
            width: width,
            height: searchHeight,
          ),

          hintText: 'Search lists',

          hintStyle: TextStyle(fontSize: 12, color: colors.muted),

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

  Widget buildListsHeader(List<MyList> visibleLists, ListSearch search) {
    final colors = AppColors.of(context);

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
                    searchHeight + (searchWidth - searchHeight) * progress;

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
                          width: searchWidth,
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

              child: buildSearchField(context),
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

                            // Fade the list content itself instead of painting
                            // a translucent gradient over the text and cards.
                            child: ShaderMask(
                              blendMode: BlendMode.dstIn,
                              shaderCallback: (bounds) {
                                final fadeStart = bounds.height > 0
                                    ? ((bounds.height - homeFadeHeight) /
                                              bounds.height)
                                          .clamp(0.0, 1.0)
                                    : 1.0;

                                final maskColors = <Color>[
                                  Colors.white,
                                  Colors.white,
                                ];

                                final stops = <double>[0.0, fadeStart];

                                for (var i = 1; i <= 48; i++) {
                                  final t = i / 48;

                                  final opacity =
                                      1.0 - Curves.easeInOutSine.transform(t);

                                  maskColors.add(
                                    Colors.white.withValues(alpha: opacity),
                                  );

                                  stops.add(fadeStart + (1.0 - fadeStart) * t);
                                }

                                return LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: maskColors,
                                  stops: stops,
                                ).createShader(bounds);
                              },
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
                  ),

                  // FLOATING ADD LIST BUTTON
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
