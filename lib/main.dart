import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:window_manager/legacy.dart';
import 'package:scroll_edge_blur/scroll_edge_blur.dart';

// ═══════════════════════════════════════
// APPLICATION SETTINGS
// ═══════════════════════════════════════

const Size windowSize = Size(400, 750);

const int previewItemCount = 4;

const double bottomFadeHeight = 160;
const double bottomToolbarMargin = 24;
const double blurStrength = 4;
const double cardFadeHeight = 38;

const animationDuration = Duration(milliseconds: 220);

bool get isDesktop =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);

// ═══════════════════════════════════════
// COLOR PALETTES
// ═══════════════════════════════════════

class AppColors {
  final Color background;
  final Color card;
  final Color ink;
  final Color muted;
  final Color border;
  final Color softGrey;
  final Color danger;
  final Color dangerBackground;
  final Color scrollbar;
  final Color selectedBorder;
  final Color shadow;

  const AppColors({
    required this.background,
    required this.card,
    required this.ink,
    required this.muted,
    required this.border,
    required this.softGrey,
    required this.danger,
    required this.dangerBackground,
    required this.scrollbar,
    required this.selectedBorder,
    required this.shadow,
  });

  static const light = AppColors(
    background: Color(0xFFF5F6F8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF20242B),
    muted: Color(0xFF747C88),
    border: Color(0xFFD9DEE5),
    softGrey: Color(0xFFEDEFF2),
    danger: Color(0xFFC43D3D),
    dangerBackground: Color(0xFFFBE8E8),
    scrollbar: Color(0xFFB9BEC7),
    selectedBorder: Color(0xFF929AA5),
    shadow: Color(0x12000000),
  );

  static const dark = AppColors(
    background: Color(0xFF141619),
    card: Color(0xFF202328),
    ink: Color(0xFFF1F3F5),
    muted: Color(0xFFA0A7B2),
    border: Color(0xFF353A42),
    softGrey: Color(0xFF30343B),
    danger: Color(0xFFF08080),
    dangerBackground: Color(0xFF43272B),
    scrollbar: Color(0xFF555C66),
    selectedBorder: Color(0xFF828C99),
    shadow: Color(0x40000000),
  );

  static AppColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

// ═══════════════════════════════════════
// INITIALIZATION
// ═══════════════════════════════════════

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (isDesktop) {
    await windowManager.ensureInitialized();

    final systemBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;

    final initialColors = systemBrightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;

    final windowOptions = WindowOptions(
      size: windowSize,
      minimumSize: windowSize,
      maximumSize: windowSize,
      center: true,
      title: "Phil's Lists",
      backgroundColor: initialColors.background,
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

// ═══════════════════════════════════════
// SMOOTH SCROLLING
// ═══════════════════════════════════════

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

    if (!hasContentDimensions) return;

    final bool isAnimating = activity is DrivenScrollActivity;

    double base = isAnimating ? (_target ?? pixels) : pixels;

    if ((base - pixels) * delta < 0) {
      base = pixels;
    }

    final double destination = (base + delta)
        .clamp(minScrollExtent, maxScrollExtent)
        .toDouble();

    if (isAnimating && destination == _target) return;

    if (!isAnimating && destination == pixels) return;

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

// ═══════════════════════════════════════
// DATA MODEL
// ═══════════════════════════════════════

class MyList {
  final int id;
  String title;
  final List<String> items;

  MyList({required this.id, required this.title, List<String>? items})
    : items = items ?? [];
}

// ═══════════════════════════════════════
// APPLICATION THEME
// ═══════════════════════════════════════

ThemeData createTheme(bool dark) {
  final colors = dark ? AppColors.dark : AppColors.light;

  final brightness = dark ? Brightness.dark : Brightness.light;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: colors.background,

    colorScheme:
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF747C88),
          brightness: brightness,
        ).copyWith(
          primary: colors.ink,
          onPrimary: colors.background,
          surface: colors.card,
          onSurface: colors.ink,
          onSurfaceVariant: colors.muted,
          surfaceContainerHigh: colors.softGrey,
          surfaceContainerHighest: colors.softGrey,
          outline: colors.selectedBorder,
          outlineVariant: colors.border,
          error: colors.danger,
          onError: colors.background,
        ),

    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      foregroundColor: colors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),

    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(colors.scrollbar),
      thickness: WidgetStateProperty.all(4.0),
      radius: const Radius.circular(20),
      crossAxisMargin: 3,
      mainAxisMargin: 8,
    ),

    dividerTheme: DividerThemeData(
      color: colors.border,
      thickness: 1,
      space: 1,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.background,

      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.border),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.selectedBorder, width: 1.5),
      ),
    ),
  );
}

// ═══════════════════════════════════════
// APPLICATION ROOT
// ═══════════════════════════════════════

class MyListApp extends StatefulWidget {
  const MyListApp({super.key});

  @override
  State<MyListApp> createState() => _MyListAppState();
}

class _MyListAppState extends State<MyListApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.system);

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,

      builder: (context, mode, child) {
        return MaterialApp(
          title: 'MyListApp',
          debugShowCheckedModeBanner: false,

          themeMode: mode,
          theme: createTheme(false),
          darkTheme: createTheme(true),

          themeAnimationDuration: animationDuration,
          themeAnimationCurve: Curves.easeInOut,

          scrollBehavior: const MaterialScrollBehavior().copyWith(
            scrollbars: false,
          ),

          home: HomePage(themeMode: _themeMode),
        );
      },
    );
  }
}

// ═══════════════════════════════════════
// SETTINGS PAGE
// ═══════════════════════════════════════

class SettingsPage extends StatelessWidget {
  final ValueNotifier<ThemeMode> themeMode;

  const SettingsPage({super.key, required this.themeMode});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,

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
          onPressed: () => Navigator.pop(context),
        ),

        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(),
          ),
        ),
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),

          children: [
            Text(
              'Appearance',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.ink,
                letterSpacing: -0.5,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.border),

                boxShadow: [
                  BoxShadow(
                    color: colors.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),

              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),

                    child: Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          color: colors.ink,
                          size: 22,
                        ),

                        const SizedBox(width: 12),

                        Text(
                          'Theme',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(),

                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: themeMode,

                    builder: (context, mode, child) {
                      return Column(
                        children: [
                          ThemeOption(
                            title: 'Light',
                            subtitle: 'Always use light mode',
                            icon: Icons.light_mode_outlined,
                            selected: mode == ThemeMode.light,
                            onTap: () {
                              themeMode.value = ThemeMode.light;
                            },
                          ),

                          ThemeOption(
                            title: 'Dark',
                            subtitle: 'Always use dark mode',
                            icon: Icons.dark_mode_outlined,
                            selected: mode == ThemeMode.dark,
                            onTap: () {
                              themeMode.value = ThemeMode.dark;
                            },
                          ),

                          ThemeOption(
                            title: 'System',
                            subtitle: 'Follow device settings',
                            icon: Icons.devices_outlined,
                            selected: mode == ThemeMode.system,
                            onTap: () {
                              themeMode.value = ThemeMode.system;
                            },
                          ),

                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Text(
              'Choose how MyListApp looks on your device.',
              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// THEME OPTION
// ═══════════════════════════════════════

class ThemeOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const ThemeOption({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),

      child: Material(
        color: selected ? colors.softGrey : Colors.transparent,

        borderRadius: BorderRadius.circular(12),

        child: ListTile(
          selected: selected,
          onTap: onTap,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),

          leading: Icon(icon, color: colors.ink, size: 23),

          title: Text(
            title,
            style: TextStyle(
              color: colors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),

          subtitle: Text(
            subtitle,
            style: TextStyle(color: colors.muted, fontSize: 12),
          ),

          trailing: Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,

            color: selected ? colors.ink : colors.muted,
            size: 21,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// HOME PAGE
// ═══════════════════════════════════════

class HomePage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeMode;

  const HomePage({super.key, required this.themeMode});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = isDesktop
      ? SmoothScrollController()
      : ScrollController();

  final Object _selectionGroup = Object();

  final List<MyList> lists = [];

  int _nextListId = 1;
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

  // OPEN SETTINGS

  void openSettings() {
    clearSelection();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsPage(themeMode: widget.themeMode),
      ),
    );
  }

  // CREATE LIST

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

            decoration: InputDecoration(hintText: hint),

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

  // DELETE LIST

  Future<void> deleteSelectedList() async {
    final list = selectedList;

    if (list == null) return;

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
        final colors = AppColors.of(dialogContext);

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
                      Icon(Icons.close_rounded, color: colors.danger, size: 20),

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

  // ═════════════════════════════════════
  // MAIN INTERFACE
  // ═════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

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
                          "Phil's Lists",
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

                  // SETTINGS BUTTON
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

            // MY LISTS HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),

              child: Row(
                children: [
                  Text(
                    'My Lists',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      color: colors.ink,
                    ),
                  ),

                  const Spacer(),

                  Text(
                    '${lists.length} '
                    '${lists.length == 1 ? 'list' : 'lists'}',

                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                ],
              ),
            ),

            // SCROLLABLE LIST AREA
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: lists.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.only(bottom: 90),
                            child: EmptyState(),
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
                                bottomFadeHeight + 16,
                              ),

                              itemCount: lists.length,

                              itemBuilder: (context, index) {
                                final list = lists[index];

                                return Padding(
                                  key: ValueKey(list.id),

                                  padding: const EdgeInsets.only(bottom: 16),

                                  child: TapRegion(
                                    groupId: _selectionGroup,

                                    child: ListCard(
                                      list: list,

                                      selected: _selectedListId == list.id,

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

                  // SMOOTH BOTTOM FADE
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: bottomFadeHeight,
                    child: BottomBlur(),
                  ),

                  // BOTTOM-RIGHT FLOATING BUTTONS
                  Positioned(
                    right: 20,
                    bottom: bottomToolbarMargin,

                    child: BottomToolbar(
                      selectionGroup: _selectionGroup,
                      hasSelection: selectedList != null,
                      onTapOutside: clearSelection,
                      onAdd: addList,
                      onDelete: deleteSelectedList,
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

// ═══════════════════════════════════════
// REUSABLE PROGRESSIVE BLUR
// ═══════════════════════════════════════

class ProgressiveFade extends StatelessWidget {
  final Color color;
  final double strength;
  final bool screenFade;

  const ProgressiveFade({
    super.key,
    required this.color,
    this.strength = blurStrength,
    this.screenFade = false,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,

        children: [
          EdgeBlur(
            edge: BlurEdge.bottom,
            sigma: strength,
            curve: Curves.easeInOutSine,
          ),

          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,

                colors: List.generate(21, (index) {
                  final t = index / 20;

                  final opacity = screenFade
                      ? t * t * t * t
                      : t * t * (3 - 2 * t);

                  return color.withValues(alpha: opacity);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// BOTTOM SCREEN BLUR
// ═══════════════════════════════════════

class BottomBlur extends StatelessWidget {
  const BottomBlur({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ProgressiveFade(color: colors.background, screenFade: true);
  }
}

// ═══════════════════════════════════════
// FLOATING BOTTOM TOOLBAR
// No background, border, shadow or padding.
// ═══════════════════════════════════════

class BottomToolbar extends StatelessWidget {
  final Object selectionGroup;
  final bool hasSelection;
  final VoidCallback onTapOutside;
  final VoidCallback onAdd;
  final VoidCallback onDelete;

  const BottomToolbar({
    super.key,
    required this.selectionGroup,
    required this.hasSelection,
    required this.onTapOutside,
    required this.onAdd,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return TapRegion(
      groupId: selectionGroup,
      onTapOutside: (_) => onTapOutside(),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          // ANIMATED DELETE BUTTON

          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: hasSelection ? 1.0 : 0.0),

            duration: animationDuration,
            curve: Curves.easeOutCubic,

            builder: (context, value, child) {
              return ClipRect(
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: value,

                  child: Opacity(
                    opacity: value,

                    child: IgnorePointer(
                      ignoring: !hasSelection,

                      child: ExcludeSemantics(
                        excluding: !hasSelection,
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
                ActionButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Delete selected list',
                  color: colors.danger,

                  backgroundColor: colors.dangerBackground,

                  size: 50,

                  onPressed: hasSelection ? onDelete : null,
                ),

                const SizedBox(width: 10),
              ],
            ),
          ),

          // ADD LIST BUTTON
          // Always visible on the right.
          ActionButton(
            icon: Icons.add_rounded,
            tooltip: 'New list',
            color: colors.background,
            backgroundColor: colors.ink,
            size: 50,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════
// EMPTY HOME PAGE
// ═══════════════════════════════════════

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Container(
              width: 80,
              height: 80,

              decoration: BoxDecoration(
                color: colors.softGrey,
                borderRadius: BorderRadius.circular(24),
              ),

              child: Icon(
                Icons.list_alt_rounded,
                size: 38,
                color: colors.muted,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'No lists yet',

              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Press + below to create your first list.',
              textAlign: TextAlign.center,

              style: TextStyle(fontSize: 13, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// REUSABLE ACTION BUTTON
// ═══════════════════════════════════════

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
    final colors = AppColors.of(context);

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

          disabledForegroundColor: colors.muted.withValues(alpha: 0.45),

          disabledBackgroundColor: colors.softGrey,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(size >= 50 ? 16 : 11),
          ),
        ),

        icon: Icon(
          icon,
          size: size >= 50
              ? 27
              : size >= 40
              ? 22
              : 18,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// LIST CARD
// ═══════════════════════════════════════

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
    final colors = AppColors.of(context);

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
              color: colors.card,

              borderRadius: BorderRadius.circular(16),

              border: Border.all(
                color: selected ? colors.selectedBorder : colors.border,

                width: selected ? 1.5 : 1,
              ),

              boxShadow: [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: selected ? 22 : 18,
                  offset: const Offset(0, 6),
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
                        color: colors.softGrey,

                        borderRadius: BorderRadius.circular(11),
                      ),

                      child: Icon(
                        Icons.format_list_bulleted_rounded,
                        color: colors.ink,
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

                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              letterSpacing: -0.3,
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            '${list.items.length} '
                            '${list.items.length == 1 ? 'item' : 'items'}',

                            style: TextStyle(fontSize: 12, color: colors.muted),
                          ),
                        ],
                      ),
                    ),

                    // CARD EDITING CONTROLS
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
                                  color: colors.ink,

                                  backgroundColor: colors.softGrey,

                                  onPressed: onRename,
                                ),

                                const SizedBox(width: 6),

                                // REMOVE ITEM
                                ActionButton(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Remove item',
                                  color: colors.danger,

                                  backgroundColor: colors.dangerBackground,

                                  onPressed: list.items.isEmpty
                                      ? null
                                      : onRemoveItem,
                                ),

                                const SizedBox(width: 6),

                                // ADD ITEM
                                ActionButton(
                                  icon: Icons.add_rounded,
                                  tooltip: 'Add item',
                                  color: colors.ink,

                                  backgroundColor: colors.softGrey,

                                  onPressed: onAddItem,
                                ),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 8),

                // EMPTY LIST
                if (list.items.isEmpty)
                  SizedBox(
                    height: 150,

                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            color: colors.muted,
                            size: 30,
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'No items yet',

                            style: TextStyle(fontSize: 12, color: colors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),

                // LIST ITEMS
                // No bullets or horizontal separators.
                if (visibleItems.isNotEmpty)
                  Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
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

                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.4,
                                    color: colors.ink,
                                  ),
                                ),
                              ),
                            ),

                          // BLURRED FIFTH ITEM PREVIEW
                          if (!selected && hiddenItems > 0)
                            ExcludeSemantics(
                              child: SizedBox(
                                height: 12,
                                width: double.infinity,

                                child: ClipRect(
                                  child: OverflowBox(
                                    alignment: Alignment.topLeft,

                                    minHeight: 36,
                                    maxHeight: 36,

                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        4,
                                        2,
                                        4,
                                        0,
                                      ),

                                      child: Text(
                                        list.items[previewItemCount],

                                        maxLines: 1,

                                        overflow: TextOverflow.ellipsis,

                                        style: TextStyle(
                                          fontSize: 14,
                                          color: colors.muted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),

                      // PROGRESSIVE CARD BLUR
                      if (!selected && hiddenItems > 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: cardFadeHeight,

                          child: ProgressiveFade(color: colors.card),
                        ),
                    ],
                  ),

                // HIDDEN ITEMS INDICATOR
                if (!selected && hiddenItems > 0) ...[
                  const SizedBox(height: 2),

                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),

                      decoration: BoxDecoration(
                        color: colors.softGrey,

                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: Row(
                        mainAxisSize: MainAxisSize.min,

                        children: [
                          Text(
                            '+ $hiddenItems more '
                            '${hiddenItems == 1 ? 'item' : 'items'}',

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
