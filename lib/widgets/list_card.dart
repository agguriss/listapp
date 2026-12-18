part of '../main.dart';

class ListCard extends StatefulWidget {
  final MyList list;
  final bool sortItemsAlphabetically;
  final VoidCallback onToggleItemSorting;
  final bool selected;
  final GlobalKey? navigationHeaderKey;
  final GlobalKey? navigationItemKey;
  final String? navigationItemId;
  final bool navigationBlink;

  final ListSearch search;

  final VoidCallback onSelect;
  final VoidCallback onRename;
  final VoidCallback onAddItem;
  final VoidCallback onDeleteList;
  final VoidCallback? onMoveList;

  final ValueChanged<int> onEditItem;
  final ValueChanged<int> onRemoveItem;

  const ListCard({
    super.key,
    required this.list,
    required this.sortItemsAlphabetically,
    required this.onToggleItemSorting,
    required this.selected,
    this.navigationHeaderKey,
    this.navigationItemKey,
    this.navigationItemId,
    this.navigationBlink = false,
    required this.search,
    required this.onSelect,
    required this.onRename,
    required this.onAddItem,
    required this.onDeleteList,
    this.onMoveList,
    required this.onEditItem,
    required this.onRemoveItem,
  });

  @override
  State<ListCard> createState() => _ListCardState();
}

class _ListCardState extends State<ListCard> {
  ListItem? _selectedItem;

  // CLEAR ITEM SELECTION WHEN UNFOCUSED

  @override
  void didUpdateWidget(covariant ListCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.selected || oldWidget.list.id != widget.list.id) {
      _selectedItem = null;
    }

    if (_selectedItem != null && !widget.list.items.contains(_selectedItem)) {
      _selectedItem = null;
    }
  }

  // SELECT ITEM USING CLICK-HOLD

  void selectItem(int index) {
    if (index < 0 || index >= widget.list.items.length) {
      return;
    }

    if (!widget.selected) return;

    setState(() {
      _selectedItem = widget.list.items[index];
    });
  }

  // CLEAR SELECTED ITEM

  void clearItemSelection() {
    if (_selectedItem == null) return;

    setState(() {
      _selectedItem = null;
    });
  }

  // DELETE ITEM

  void deleteItem(int index) {
    clearItemSelection();
    widget.onRemoveItem(index);
  }

  // EDIT ITEM

  void editSelectedItem(int index) {
    clearItemSelection();
    widget.onEditItem(index);
  }

  // ═════════════════════════════════════
  // INDIVIDUAL ITEM ROW
  // ═════════════════════════════════════

  Widget buildItem(int index) {
    final colors = AppColors.of(context);

    final item = widget.list.items[index];

    final itemSelected = widget.selected && identical(_selectedItem, item);

    // SEARCH MATCH HIGHLIGHT

    final searchMatched = widget.search.matchesItem(item);

    return TapRegion(
      key: ObjectKey(item),

      onTapOutside: itemSelected ? (_) => clearItemSelection() : null,

      child: _NavigationFlash(
        key: widget.navigationItemId == item.id
            ? widget.navigationItemKey
            : null,
        active: widget.navigationBlink && widget.navigationItemId == item.id,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),

          child: _SearchMatchPulseInk(
            matched: searchMatched,
            baseColor: itemSelected ? colors.softGrey : Colors.transparent,
            highlightColor: colors.searchHighlight,
            borderColor: itemSelected
                ? colors.selectedBorder
                : Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),

              hoverColor: colors.softGrey.withValues(
                alpha: searchMatched ? 0.18 : 0.65,
              ),

              highlightColor: Colors.transparent,
              splashColor: Colors.transparent,

              mouseCursor: SystemMouseCursors.click,

              // NORMAL CLICK
              onTap: () {
                clearItemSelection();
              },

              // CLICK-HOLD SELECTION
              onLongPress: () {
                selectItem(index);
              },

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,

                children: [
                  // ITEM TITLE AND DESCRIPTION

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        mainAxisSize: MainAxisSize.min,

                        children: [
                          // ITEM TITLE

                          Text(
                            item.title,

                            maxLines: widget.selected ? null : 1,
                            softWrap: widget.selected,
                            overflow: widget.selected
                                ? TextOverflow.clip
                                : TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: itemTitleSize,
                              fontWeight: FontWeight.w500,
                              height: itemTitleLineHeight,
                              color: colors.ink,
                            ),
                          ),

                          // ALWAYS RESERVE DESCRIPTION SPACE
                          const SizedBox(height: itemDescriptionSpacing),

                          Text(
                            item.description.isEmpty
                                ? '\u00A0'
                                : item.description,

                            maxLines: widget.selected ? null : 1,
                            softWrap: widget.selected,
                            overflow: widget.selected
                                ? TextOverflow.clip
                                : TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: itemDescriptionSize,
                              fontWeight: FontWeight.w400,
                              height: itemDescriptionLineHeight,
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ANIMATED ITEM ACTION BUTTONS
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: itemSelected ? 1.0 : 0.0),

                    duration: animationDuration,
                    curve: Curves.easeInOutCubic,

                    builder: (context, value, child) {
                      return ClipRect(
                        child: Align(
                          alignment: Alignment.centerRight,
                          widthFactor: value,

                          child: Opacity(
                            opacity: value,

                            child: IgnorePointer(
                              ignoring: !itemSelected,

                              child: ExcludeSemantics(
                                excluding: !itemSelected,
                                child: child,
                              ),
                            ),
                          ),
                        ),
                      );
                    },

                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),

                      child: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          // EDIT ITEM

                          ActionButton(
                            icon: Icons.edit_outlined,
                            tooltip: tr(context, 'Edit item'),

                            color: colors.ink,
                            backgroundColor: colors.border,

                            size: 28,

                            onPressed: () {
                              editSelectedItem(index);
                            },
                          ),

                          const SizedBox(width: 6),

                          // DELETE ITEM
                          ActionButton(
                            icon: Icons.close_rounded,
                            tooltip: tr(context, 'Remove item'),

                            color: colors.danger,
                            backgroundColor: colors.dangerBackground,

                            size: 28,

                            onPressed: () {
                              deleteItem(index);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // ANIMATED VERTICAL SECTION
  // ═════════════════════════════════════

  Widget animatedSection({
    required double progress,
    required Widget child,
    required bool interactive,
  }) {
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: progress,

        child: Opacity(
          opacity: progress,

          child: IgnorePointer(
            ignoring: !interactive,

            child: ExcludeSemantics(excluding: !interactive, child: child),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // LIST HEADER
  // ═════════════════════════════════════

  List<int> get sortedItemIndices {
    final items = widget.list.items;
    final indices = List<int>.generate(items.length, (index) => index);
    if (widget.sortItemsAlphabetically) {
      indices.sort((a, b) {
        final comparison = _compareNaturalTitles(
          items[a].title,
          items[b].title,
        );
        return comparison != 0 ? comparison : a.compareTo(b);
      });
    }
    return indices;
  }

  Widget buildItemSortButton() {
    final colors = AppColors.of(context);
    final alphabetical = widget.sortItemsAlphabetically;
    final isGreek = greek(context);
    return ActionButton(
      icon: alphabetical ? Icons.sort_by_alpha_rounded : Icons.sort_rounded,
      tooltip: alphabetical
          ? (isGreek ? 'Στοιχεία: Αλφαβητικά' : 'Items: Alphabetical')
          : (isGreek ? 'Στοιχεία: Αρχική σειρά' : 'Items: Added first'),
      color: colors.ink,
      backgroundColor: colors.softGrey,
      onPressed: () {
        clearItemSelection();
        widget.onToggleItemSorting();
      },
    );
  }

  Widget buildHeader() {
    final colors = AppColors.of(context);
    final list = widget.list;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                list.displayTitle,

                maxLines: widget.selected ? null : 1,
                overflow: widget.selected
                    ? TextOverflow.clip
                    : TextOverflow.ellipsis,

                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            // HEADER BUTTONS APPEAR ONLY
            // WHEN MANUALLY FOCUSED.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: widget.selected ? 1.0 : 0.0),

              duration: listFocusDuration,
              curve: Curves.easeInOutCubic,

              builder: (context, progress, child) {
                return ClipRect(
                  child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: progress,

                    child: Opacity(
                      opacity: progress,

                      child: IgnorePointer(
                        ignoring: !widget.selected,

                        child: ExcludeSemantics(
                          excluding: !widget.selected,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                );
              },

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  // 1. RENAME LIST

                  buildItemSortButton(),
                  const SizedBox(width: 6),
                  ActionButton(
                    icon: Icons.edit_outlined,
                    tooltip: tr(context, 'Rename list'),

                    color: colors.ink,
                    backgroundColor: colors.softGrey,

                    onPressed: widget.onRename,
                  ),

                  const SizedBox(width: 6),

                  // 2. ADD ITEM
                  ActionButton(
                    icon: Icons.add_rounded,
                    tooltip: tr(context, 'Add item'),

                    color: colors.ink,
                    backgroundColor: colors.softGrey,

                    onPressed: widget.onAddItem,
                  ),

                  const SizedBox(width: 6),

                  // 3. DELETE LIST
                  ActionButton(
                    icon: Icons.close_rounded,
                    tooltip: tr(context, 'Delete list'),

                    color: colors.danger,
                    backgroundColor: colors.dangerBackground,

                    onPressed: widget.onDeleteList,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: widget.selected ? 0.5 : 0.0,
              duration: listFocusDuration,
              curve: Curves.easeInOutCubic,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: colors.muted,
              ),
            ),
          ],
        ),
        if (list.description.trim().isNotEmpty) ...[
          const SizedBox(height: 4),

          Text(
            list.description.trim(),
            maxLines: widget.selected ? null : 2,
            overflow: widget.selected
                ? TextOverflow.clip
                : TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: colors.muted, height: 1.25),
          ),
        ],
        const SizedBox(height: 3),

        Text(
          greek(context)
              ? '${list.items.length} ${list.items.length == 1 ? 'στοιχείο' : 'στοιχεία'}'
              : '${list.items.length} ${list.items.length == 1 ? 'item' : 'items'}',

          style: TextStyle(fontSize: 12, color: colors.muted),
        ),
      ],
    );
  }

  // ═════════════════════════════════════
  // EMPTY LIST CONTENT
  // ═════════════════════════════════════

  Widget buildEmptyList() {
    final colors = AppColors.of(context);

    return SizedBox(
      height: 150,

      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(Icons.assignment_outlined, color: colors.muted, size: 30),

            const SizedBox(height: 8),

            Text(
              tr(context, 'No items yet'),

              style: TextStyle(fontSize: 12, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // BLURRED FIFTH ITEM PREVIEW
  // ═════════════════════════════════════

  Widget buildFifthItemPreview() {
    final colors = AppColors.of(context);

    final item = widget.list.items[sortedItemIndices[previewItemCount]];

    return SizedBox(
      height: 12,
      width: double.infinity,

      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minHeight: 36,
          maxHeight: 36,

          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),

            child: Text(
              item.title,

              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                fontSize: itemTitleSize,
                fontWeight: FontWeight.w500,
                color: colors.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // HIDDEN ITEMS INDICATOR
  // ═════════════════════════════════════

  Widget buildHiddenIndicator(int hiddenCount) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),

          decoration: BoxDecoration(
            color: colors.softGrey,
            borderRadius: BorderRadius.circular(20),
          ),

          child: Row(
            mainAxisSize: MainAxisSize.min,

            children: [
              Text(
                greek(context)
                    ? '+ $hiddenCount ${hiddenCount == 1 ? 'ακόμη στοιχείο' : 'ακόμη στοιχεία'}'
                    : '+ $hiddenCount more ${hiddenCount == 1 ? 'item' : 'items'}',

                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              ),

              const SizedBox(width: 4),

              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: colors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════
  // CARD INTERFACE
  // ═════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final list = widget.list;

    final bool expanded = widget.selected;

    final orderedIndices = sortedItemIndices;
    final previewCount = list.items.length < previewItemCount
        ? list.items.length
        : previewItemCount;

    final hiddenCount = list.items.length - previewCount;

    final hasHiddenItems = hiddenCount > 0;

    final previewItems = [
      for (int index = 0; index < previewCount; index++)
        buildItem(orderedIndices[index]),
    ];
    Widget? extraItems;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: expanded ? 1.0 : 0.0),

      duration: listFocusDuration,
      curve: Curves.easeInOutCubic,

      builder: (context, progress, child) {
        final previewProgress = 1.0 - progress;

        return AnimatedContainer(
          duration: animationDuration,
          curve: Curves.easeInOutCubic,

          constraints: const BoxConstraints(minHeight: 250),

          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(16),

            border: Border.all(
              color: widget.selected ? colors.selectedBorder : colors.border,

              width: widget.selected ? 1.5 : 1,
            ),

            boxShadow: [
              BoxShadow(
                color: colors.shadow,
                blurRadius: widget.selected ? 22 : 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // LIST HEADER

              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    clearItemSelection();
                    widget.onSelect();
                  },
                  child: _NavigationFlash(
                    key: widget.navigationHeaderKey,
                    active:
                        widget.navigationBlink &&
                        widget.navigationItemId == null,
                    child: buildHeader(),
                  ),
                ),
              ),
              if (widget.selected && widget.onMoveList != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: widget.onMoveList,
                    icon: const Icon(Icons.folder_outlined, size: 17),
                    label: Text(
                      greek(context) ? 'Μετακίνηση λίστας' : 'Move list',
                    ),
                    style: TextButton.styleFrom(foregroundColor: colors.muted),
                  ),
                ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 8),

              // EMPTY LIST
              if (list.items.isEmpty) buildEmptyList(),

              // LIST CONTENT
              if (list.items.isNotEmpty)
                Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        // FIRST FOUR ITEMS

                        ...previewItems,

                        // EXTRA ITEMS
                        // Expand and collapse smoothly.
                        if (hasHiddenItems && (expanded || progress > 0))
                          animatedSection(
                            progress: progress,
                            interactive: expanded,

                            child: extraItems ??= Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                for (
                                  int index = previewCount;
                                  index < list.items.length;
                                  index++
                                )
                                  buildItem(orderedIndices[index]),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

              // HIDDEN ITEM INDICATOR
              if (hasHiddenItems && (!expanded || previewProgress > 0))
                animatedSection(
                  progress: previewProgress,
                  interactive: !expanded,

                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (!widget.selected) {
                          clearItemSelection();
                          widget.onSelect();
                        }
                      },
                      child: buildHiddenIndicator(hiddenCount),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// Pulse only when an item first becomes a search match. Keep the existing
// InkWell, selection border and original palette; never loop the animation.
class _SearchMatchPulseInk extends StatefulWidget {
  final bool matched;
  final Color baseColor;
  final Color highlightColor;
  final Color borderColor;
  final Widget child;

  const _SearchMatchPulseInk({
    required this.matched,
    required this.baseColor,
    required this.highlightColor,
    required this.borderColor,
    required this.child,
  });

  @override
  State<_SearchMatchPulseInk> createState() => _SearchMatchPulseInkState();
}

class _SearchMatchPulseInkState extends State<_SearchMatchPulseInk>
    with SingleTickerProviderStateMixin {
  static const double restingStrength = 0.45;
  late final AnimationController _pulse;
  static final _strength = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0.30,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 25,
    ),
    TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 15),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.0,
        end: restingStrength,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 60,
    ),
  ]);

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: 1.0,
    );
    if (widget.matched) _pulse.forward(from: 0.0);
  }

  @override
  void didUpdateWidget(covariant _SearchMatchPulseInk oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.matched && !oldWidget.matched) {
      _pulse.forward(from: 0.0);
    } else if (!widget.matched && oldWidget.matched) {
      _pulse.stop();
      _pulse.value = 1.0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return AnimatedBuilder(
      animation: _pulse,
      child: widget.child,
      builder: (context, child) {
        final strength = !widget.matched
            ? 0.0
            : reducedMotion
            ? restingStrength
            : _strength.transform(_pulse.value);
        final color = Color.alphaBlend(
          widget.highlightColor.withValues(alpha: strength),
          widget.baseColor,
        );
        return Ink(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: widget.borderColor),
          ),
          child: child,
        );
      },
    );
  }
}

// A single transient highlight, independent of the retained search query.
class _NavigationFlash extends StatelessWidget {
  final bool active;
  final Widget child;
  const _NavigationFlash({
    super.key,
    required this.active,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: active ? 0.55 : 0.0),
      duration: const Duration(milliseconds: 180),
      child: child,
      builder: (context, strength, child) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: AppColors.of(context).searchHighlight
              .withValues(alpha: strength),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      ),
    );
  }
}
