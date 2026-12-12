import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:window_manager/legacy.dart';

// ─────────────────────────────────────
// APPLICATION SETTINGS
// ─────────────────────────────────────

const Color background = Color(0xFFF5F6F8);
const Color ink = Color(0xFF20242B);
const Color muted = Color(0xFF858C96);
const Color border = Color(0xFFD9DEE5);
const Color softGrey = Color(0xFFF3F4F6);
const Color danger = Color(0xFFC43D3D);
const Color dangerBackground = Color(0xFFFBE8E8);

const Size windowSize = Size(400, 750);

const int previewItemCount = 5;

const animationDuration = Duration(milliseconds: 220);

bool get isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);

// ─────────────────────────────────────
// INITIALIZATION
// ─────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (isDesktop) {
    await windowManager.ensureInitialized();

    const windowOptions = WindowOptions(
      size: windowSize,
      minimumSize: windowSize,
      maximumSize: windowSize,
      center: true,
      title: 'MyListApp',
      backgroundColor: background,
    );

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setResizable(false);
      await windowManager.setMaximizable(false);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android)) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  runApp(const MyListApp());
}

// ─────────────────────────────────────
// SMOOTH SCROLLING
// ─────────────────────────────────────

class SmoothScrollController extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return SmoothScrollPosition(
      physics: physics,
      context: context,
      oldPosition: oldPosition,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
    );
  }
}

class SmoothScrollPosition extends ScrollPositionWithSingleContext {
  SmoothScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    super.initialPixels,
    super.keepScrollOffset,
  });

  double? _target;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      _target = null;
      super.pointerScroll(delta);
      return;
    }

    if (!hasContentDimensions) {
      super.pointerScroll(delta);
      return;
    }

    final bool isAnimating = activity is DrivenScrollActivity;

    double base = isAnimating ? (_target ?? pixels) : pixels;

    if ((base - pixels) * delta < 0) {
      base = pixels;
    }

    final double destination = (base + delta)
        .clamp(minScrollExtent, maxScrollExtent)
        .toDouble();

    if (isAnimating && destination == _target) {
      return;
    }

    _target = destination;

    updateUserScrollDirection(
      delta < 0 ? ScrollDirection.forward : ScrollDirection.reverse,
    );

    unawaited(
      animateTo(
        destination,
        duration: animationDuration,
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

// ─────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────

class MyList {
  final int id;
  String title;
  final List<String> items;

  MyList({required this.id, required this.title, List<String>? items})
    : items = items ?? [];
}

// ─────────────────────────────────────
// APPLICATION THEME
// ─────────────────────────────────────

class MyListApp extends StatelessWidget {
  const MyListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyListApp',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,

      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: false,
      ),

      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: background,

        colorScheme: const ColorScheme.light(
          primary: ink,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: ink,
          error: danger,
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),

        scrollbarTheme: ScrollbarThemeData(
          thumbColor: WidgetStateProperty.all(const Color(0xFFB9BEC7)),
          thickness: WidgetStateProperty.all(4.0),
          radius: const Radius.circular(20),
          crossAxisMargin: 3,
          mainAxisMargin: 8,
        ),

        dividerTheme: const DividerThemeData(
          color: border,
          thickness: 1,
          space: 1,
        ),
      ),

      home: const HomePage(),
    );
  }
}

// ─────────────────────────────────────
// SETTINGS PAGE
// ─────────────────────────────────────

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),

        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(),
          ),
        ),
      ),

      // Empty for now.
      body: const SizedBox.expand(),
    );
  }
}

// ─────────────────────────────────────
// HOME PAGE
// ─────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = isDesktop
      ? SmoothScrollController()
      : ScrollController();

  final Object _selectionGroup = Object();

  final List<MyList> lists = [
    MyList(id: 1, title: 'List 1'),
    MyList(id: 2, title: 'List 2'),
    MyList(id: 3, title: 'List 3'),
  ];

  int _nextListId = 4;
  int? _selectedListId;

  // FIND SELECTED LIST

  MyList? get selectedList {
    for (final list in lists) {
      if (list.id == _selectedListId) {
        return list;
      }
    }

    return null;
  }

  // SELECT LIST

  void selectList(MyList list) {
    if (_selectedListId == list.id) return;

    setState(() {
      _selectedListId = list.id;
    });
  }

  // UNFOCUS LIST

  void clearSelection() {
    if (_selectedListId == null) return;

    setState(() {
      _selectedListId = null;
    });
  }

  // OPEN SETTINGS PAGE

  void openSettings() {
    clearSelection();

    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => const SettingsPage()));
  }

  // CREATE NEW LIST

  void addList() {
    setState(() {
      final id = _nextListId++;

      lists.add(MyList(id: id, title: 'List $id'));

      _selectedListId = null;
    });
  }

  // TEXT INPUT DIALOG

  Future<String?> showInputDialog({
    required String title,
    required String hint,
    required String action,
    String initialValue = '',
  }) async {
    String value = initialValue;

    return showDialog<String>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),

          content: TextFormField(
            initialValue: initialValue,
            autofocus: true,
            textInputAction: TextInputAction.done,

            decoration: InputDecoration(
              hintText: hint,

              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            onChanged: (text) {
              value = text;
            },

            onFieldSubmitted: (text) {
              if (text.trim().isNotEmpty) {
                Navigator.pop(dialogContext, text.trim());
              }
            },
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),

            FilledButton(
              onPressed: () {
                if (value.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, value.trim());
                }
              },
              child: Text(action),
            ),
          ],
        );
      },
    );
  }

  // RENAME LIST

  Future<void> renameList(MyList list) async {
    final result = await showInputDialog(
      title: 'Rename list',
      hint: 'Enter list name',
      action: 'Save',
      initialValue: list.title,
    );

    if (!mounted || result == null || result.isEmpty || !lists.contains(list)) {
      return;
    }

    setState(() {
      list.title = result;
    });
  }

  // DELETE SELECTED LIST

  Future<void> deleteSelectedList() async {
    final list = selectedList;

    if (list == null) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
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
                backgroundColor: danger,
                foregroundColor: Colors.white,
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

    if (confirmed != true || !mounted) return;

    setState(() {
      lists.removeWhere((item) => item.id == list.id);

      _selectedListId = null;
    });
  }

  // ADD ITEM

  Future<void> addItem(MyList list) async {
    final result = await showInputDialog(
      title: 'Add to ${list.title}',
      hint: 'Enter item name',
      action: 'Add',
    );

    if (!mounted || result == null || result.isEmpty || !lists.contains(list)) {
      return;
    }

    setState(() {
      list.items.add(result);
    });
  }

  // REMOVE ITEM

  Future<void> removeItem(MyList list) async {
    if (list.items.isEmpty) return;

    final index = await showDialog<int>(
      context: context,

      builder: (dialogContext) {
        return SimpleDialog(
          title: const Text('Remove item'),

          children: [
            for (int i = 0; i < list.items.length; i++)
              SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(dialogContext, i);
                },

                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),

                  child: Row(
                    children: [
                      const Icon(Icons.close_rounded, color: danger, size: 20),

                      const SizedBox(width: 12),

                      Expanded(child: Text(list.items[i])),
                    ],
                  ),
                ),
              ),

            const Divider(),

            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );

    if (!mounted ||
        index == null ||
        !lists.contains(list) ||
        index >= list.items.length) {
      return;
    }

    setState(() {
      list.items.removeAt(index);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────
  // MAIN INTERFACE
  // ─────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // APPLICATION HEADER

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),

              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          'MyListApp',

                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                            color: ink,
                          ),
                        ),

                        SizedBox(height: 4),

                        Text(
                          'Keep everything organized.',

                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // DELETE ENTIRE LIST
                  TapRegion(
                    groupId: _selectionGroup,

                    onTapOutside: (_) {
                      clearSelection();
                    },

                    child: ActionButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Delete selected list',
                      color: danger,
                      backgroundColor: dangerBackground,
                      size: 40,

                      onPressed: selectedList == null
                          ? null
                          : deleteSelectedList,
                    ),
                  ),

                  const SizedBox(width: 6),

                  // CREATE NEW LIST
                  ActionButton(
                    icon: Icons.add_rounded,
                    tooltip: 'New list',
                    color: Colors.white,
                    backgroundColor: ink,
                    size: 40,
                    onPressed: addList,
                  ),

                  const SizedBox(width: 6),

                  // SETTINGS BUTTON
                  ActionButton(
                    icon: Icons.settings_outlined,
                    tooltip: 'Settings',
                    color: ink,
                    backgroundColor: const Color(0xFFE7E9ED),
                    size: 40,
                    onPressed: openSettings,
                  ),
                ],
              ),
            ),

            // HEADER SEPARATOR
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(),
            ),

            // MY LISTS HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),

              child: Row(
                children: [
                  const Text(
                    'My Lists',

                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      color: ink,
                    ),
                  ),

                  const Spacer(),

                  Text(
                    '${lists.length} '
                    '${lists.length == 1 ? 'list' : 'lists'}',

                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),

            // SCROLLABLE LIST AREA
            Expanded(
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: isDesktop,
                interactive: true,

                child: ListView.builder(
                  controller: _scrollController,

                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),

                  itemCount: lists.isEmpty ? 1 : lists.length,

                  itemBuilder: (context, index) {
                    if (lists.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(30),

                        child: Column(
                          children: [
                            Icon(
                              Icons.list_alt_rounded,
                              size: 44,
                              color: muted,
                            ),

                            SizedBox(height: 12),

                            Text(
                              'No lists yet',

                              style: TextStyle(color: muted),
                            ),

                            SizedBox(height: 8),

                            Text(
                              'Press + to create a list.',

                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    }

                    final list = lists[index];

                    final bool isSelected = _selectedListId == list.id;

                    return Padding(
                      key: ValueKey(list.id),

                      padding: const EdgeInsets.only(bottom: 16),

                      child: TapRegion(
                        groupId: _selectionGroup,

                        child: ListCard(
                          list: list,
                          selected: isSelected,

                          onSelect: () => selectList(list),

                          onRename: () => renameList(list),

                          onAddItem: () => addItem(list),

                          onRemoveItem: () => removeItem(list),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────
// REUSABLE ACTION BUTTON
// ─────────────────────────────────────

class ActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color backgroundColor;
  final VoidCallback? onPressed;
  final double size;

  const ActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.backgroundColor,
    required this.onPressed,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,

      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,

        style: IconButton.styleFrom(
          foregroundColor: color,
          backgroundColor: backgroundColor,

          disabledForegroundColor: const Color(0xFFBCC1C8),

          disabledBackgroundColor: const Color(0xFFE9EBEF),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),

        icon: Icon(icon, size: size >= 40 ? 22 : 18),
      ),
    );
  }
}

// ─────────────────────────────────────
// LIST CARD
// ─────────────────────────────────────

class ListCard extends StatelessWidget {
  final MyList list;
  final bool selected;

  final VoidCallback onSelect;
  final VoidCallback onRename;
  final VoidCallback onAddItem;
  final VoidCallback onRemoveItem;

  const ListCard({
    super.key,
    required this.list,
    required this.selected,
    required this.onSelect,
    required this.onRename,
    required this.onAddItem,
    required this.onRemoveItem,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> visibleItems = selected
        ? list.items
        : list.items.take(previewItemCount).toList();

    final int hiddenItems = list.items.length - visibleItems.length;

    return MouseRegion(
      cursor: SystemMouseCursors.click,

      child: GestureDetector(
        onTap: onSelect,
        behavior: HitTestBehavior.opaque,

        child: AnimatedSize(
          duration: animationDuration,
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,

          child: AnimatedContainer(
            duration: animationDuration,
            curve: Curves.easeOutCubic,

            constraints: const BoxConstraints(minHeight: 250),

            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius: BorderRadius.circular(16),

              border: Border.all(
                color: selected ? const Color(0xFF929AA5) : border,

                width: selected ? 1.5 : 1,
              ),

              boxShadow: [
                BoxShadow(
                  color: selected
                      ? const Color(0x20000000)
                      : const Color(0x12000000),

                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),

                const BoxShadow(
                  color: Color(0x05000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // CARD HEADER

                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,

                      decoration: BoxDecoration(
                        color: softGrey,

                        borderRadius: BorderRadius.circular(11),
                      ),

                      child: const Icon(
                        Icons.format_list_bulleted_rounded,
                        color: ink,
                        size: 21,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Text(
                            list.title,

                            overflow: TextOverflow.ellipsis,

                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: ink,
                              letterSpacing: -0.3,
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            '${list.items.length} '
                            '${list.items.length == 1 ? 'item' : 'items'}',

                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),

                    // EDITING CONTROLS
                    AnimatedSize(
                      duration: animationDuration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.centerRight,

                      child: selected
                          ? Row(
                              mainAxisSize: MainAxisSize.min,

                              children: [
                                // RENAME LIST

                                ActionButton(
                                  icon: Icons.edit_outlined,

                                  tooltip: 'Rename list',
                                  color: ink,
                                  backgroundColor: softGrey,
                                  onPressed: onRename,
                                ),

                                const SizedBox(width: 6),

                                // REMOVE ITEM
                                ActionButton(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Remove item',
                                  color: danger,

                                  backgroundColor: dangerBackground,

                                  onPressed: list.items.isEmpty
                                      ? null
                                      : onRemoveItem,
                                ),

                                const SizedBox(width: 6),

                                // ADD ITEM
                                ActionButton(
                                  icon: Icons.add_rounded,
                                  tooltip: 'Add item',
                                  color: ink,
                                  backgroundColor: softGrey,
                                  onPressed: onAddItem,
                                ),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),

                // KEEP ONLY THE HEADER SEPARATOR
                const SizedBox(height: 14),

                const Divider(),

                const SizedBox(height: 8),

                // EMPTY LIST
                if (list.items.isEmpty)
                  const SizedBox(
                    height: 150,

                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            color: Color(0xFFB4BBC5),
                            size: 30,
                          ),

                          SizedBox(height: 8),

                          Text(
                            'No items yet',

                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ),

                // LIST ITEMS
                // No bullets or horizontal separators.
                for (final item in visibleItems)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),

                    child: SizedBox(
                      width: double.infinity,

                      child: Text(
                        item,

                        maxLines: selected ? null : 1,

                        overflow: selected
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: ink,
                        ),
                      ),
                    ),
                  ),

                // HIDDEN ITEMS INDICATOR
                if (!selected && hiddenItems > 0) ...[
                  const SizedBox(height: 12),

                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),

                      decoration: BoxDecoration(
                        color: softGrey,

                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Text(
                            '+ $hiddenItems more '
                            '${hiddenItems == 1 ? 'item' : 'items'}',

                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: muted,
                            ),
                          ),

                          const SizedBox(width: 4),

                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: muted,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
