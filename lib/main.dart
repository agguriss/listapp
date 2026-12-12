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

const String appName = "Phil's Lists";

const Size windowSize = Size(400, 750);

const int previewItemCount = 4;

const double bottomFadeHeight = 160;
const double bottomToolbarMargin = 24;
const double blurStrength = 4;
const double cardFadeHeight = 38;

const animationDuration = Duration(milliseconds: 220);
const listFocusDuration = Duration(milliseconds: 350);

const searchAnimationDuration = Duration(milliseconds: 400);
const searchAnimationCurve = Curves.easeInOutCubic;

// ITEM SETTINGS

const double itemTitleSize = 14;
const double itemDescriptionSize = 11;
const double itemDescriptionSpacing = 0;
const double itemTitleLineHeight = 1.15;
const double itemDescriptionLineHeight = 1.2;

const int maxItemTitleLength = 30;
const int maxItemDescriptionLength = 45;

// SEARCH SETTINGS

const double searchWidth = 170;
const double searchHeight = 40;

const List<String> reservedPrefixes = ['item:', 'desc:'];
// SPLASH SCREEN SETTINGS

const Color splashBackground = Color(0xFF20242B);
const Duration splashDuration = Duration(seconds: 2);
const double splashLogoSize = 160;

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
  final Color searchHighlight;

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
    required this.searchHighlight,
  });

  // LIGHT THEME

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
    searchHighlight: Color(0xFFFFF0C2),
  );

  // DARK THEME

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
    searchHighlight: Color(0xFF493C23),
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

    final windowOptions = WindowOptions(
      size: windowSize,
      minimumSize: windowSize,
      maximumSize: windowSize,
      center: true,
      title: appName,
      backgroundColor: splashBackground,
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
// DATA MODELS
// ═══════════════════════════════════════

class ListItem {
  String title;
  String description;

  ListItem({required this.title, this.description = ''});
}

class MyList {
  final int id;
  String title;
  final List<ListItem> items;

  MyList({required this.id, required this.title, List<ListItem>? items})
    : items = items ?? [];
}

// ═══════════════════════════════════════
// SEARCH MODES
// ═══════════════════════════════════════

enum SearchMode { list, item, description }

class ListSearch {
  final SearchMode mode;
  final String term;

  const ListSearch({required this.mode, required this.term});

  factory ListSearch.parse(String input) {
    final query = input.trim().toLowerCase();

    if (query.startsWith('item:')) {
      return ListSearch(mode: SearchMode.item, term: query.substring(5).trim());
    }

    if (query.startsWith('desc:')) {
      return ListSearch(
        mode: SearchMode.description,
        term: query.substring(query.indexOf(':') + 1).trim(),
      );
    }

    return ListSearch(mode: SearchMode.list, term: query);
  }

  bool get isActive => term.isNotEmpty;

  bool get isItemSearch => isActive && mode != SearchMode.list;

  bool matchesItem(ListItem item) {
    if (!isActive) return false;

    switch (mode) {
      case SearchMode.item:
        return item.title.toLowerCase().contains(term);

      case SearchMode.description:
        return item.description.toLowerCase().contains(term);

      case SearchMode.list:
        return false;
    }
  }

  bool matchesList(MyList list) {
    if (!isActive) return true;

    switch (mode) {
      case SearchMode.list:
        return list.title.toLowerCase().contains(term);

      case SearchMode.item:
      case SearchMode.description:
        return list.items.any(matchesItem);
    }
  }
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

class _MyListAppState extends State<MyListApp>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.system);

  late final AnimationController _splashController;

  @override
  void initState() {
    super.initState();

    _splashController = AnimationController(
      vsync: this,
      duration: splashDuration,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _splashController.forward();
      }
    });
  }

  @override
  void dispose() {
    _splashController.dispose();
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,

      builder: (context, mode, child) {
        return MaterialApp(
          title: appName,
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

          builder: (context, child) {
            return AnimatedBuilder(
              animation: _splashController,
              child: child,

              builder: (context, child) {
                final progress = _splashController.value;

                final splashVisible = progress < 1;

                final fadeProgress = const Interval(
                  0.875,
                  1.0,
                  curve: Curves.easeInOut,
                ).transform(progress);

                return Stack(
                  fit: StackFit.expand,

                  children: [
                    IgnorePointer(
                      ignoring: splashVisible,

                      child: ExcludeSemantics(
                        excluding: splashVisible,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),

                    if (splashVisible)
                      Positioned.fill(
                        child: Opacity(
                          opacity: 1.0 - fadeProgress,

                          child: SplashScreen(progress: progress),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════
// ANIMATED SPLASH SCREEN
// ═══════════════════════════════════════

class SplashScreen extends StatelessWidget {
  final double progress;

  const SplashScreen({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final checkProgress = const Interval(
      0.30,
      0.55,
      curve: Curves.easeOutBack,
    ).transform(progress);

    return ColoredBox(
      color: splashBackground,

      child: Center(
        child: Semantics(
          label: appName,

          child: CustomPaint(
            size: const Size(splashLogoSize, splashLogoSize),

            painter: SplashLogoPainter(checkScale: checkProgress),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// SPLASH SCREEN LOGO
// ═══════════════════════════════════════

class SplashLogoPainter extends CustomPainter {
  final double checkScale;

  const SplashLogoPainter({required this.checkScale});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    canvas.scale(size.width / 120, size.height / 120);

    // LETTER P

    final pPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final pPath = Path()
      ..moveTo(37, 88)
      ..lineTo(37, 32)
      ..lineTo(60, 32)
      ..cubicTo(88, 32, 88, 65, 60, 65)
      ..lineTo(37, 65);

    canvas.drawPath(pPath, pPaint);

    // CHECKMARK

    if (checkScale > 0) {
      final checkPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      final checkPath = Path()
        ..moveTo(60, 83)
        ..lineTo(70, 93)
        ..lineTo(92, 71);

      canvas.save();

      canvas.translate(76, 82);
      canvas.scale(checkScale, checkScale);
      canvas.translate(-76, -82);

      canvas.drawPath(checkPath, checkPaint);

      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SplashLogoPainter oldDelegate) {
    return oldDelegate.checkScale != checkScale;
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
              'Choose how $appName looks on your device.',

              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
            const SizedBox(height: 28),

            const AppGuide(),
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

  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  final Object _selectionGroup = Object();

  final List<MyList> lists = [];

  int _nextListId = 1;
  int? _selectedListId;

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
        builder: (context) => SettingsPage(themeMode: widget.themeMode),
      ),
    );
  }

  // ═════════════════════════════════════
  // CREATE LIST
  // ═════════════════════════════════════

  void addList() {
    _searchFocusNode.unfocus();
    _searchController.clear();

    setState(() {
      final id = _nextListId++;

      lists.add(MyList(id: id, title: 'List $id'));

      _selectedListId = null;
      _searchQuery = '';
    });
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

  Future<String?> showInputDialog({
    required String title,
    required String hint,
    required String action,
    String initialValue = '',
  }) {
    final formKey = GlobalKey<FormState>();

    String value = initialValue;

    return showDialog<String>(
      context: context,

      builder: (dialogContext) {
        void submit() {
          if (formKey.currentState?.validate() != true) {
            return;
          }

          Navigator.pop(dialogContext, value.trim());
        }

        return AlertDialog(
          title: Text(title),

          content: Form(
            key: formKey,

            child: TextFormField(
              initialValue: initialValue,
              autofocus: true,
              maxLines: 1,

              textInputAction: TextInputAction.done,

              inputFormatters: [
                FilteringTextInputFormatter.singleLineFormatter,
              ],

              decoration: InputDecoration(hintText: hint, errorMaxLines: 3),

              onChanged: (text) {
                value = text;
              },

              validator: validateListName,

              onFieldSubmitted: (_) => submit(),
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },

              child: const Text('Cancel'),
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
      title: 'Rename list',
      hint: 'Enter list name',
      action: 'Save',
      initialValue: list.title,
    );

    if (!mounted ||
        result == null ||
        validateListName(result) != null ||
        !lists.contains(list)) {
      return;
    }

    setState(() {
      list.title = result;

      if (!currentSearch.matchesList(list)) {
        _selectedListId = null;
      }
    });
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

            ListItem(title: title.trim(), description: description.trim()),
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

          prefixIcon: Icon(Icons.search_rounded, size: 18, color: colors.muted),

          prefixIconConstraints: const BoxConstraints.tightFor(
            width: 30,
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

              icon: Icon(Icons.close_rounded, size: 16, color: colors.muted),

              padding: EdgeInsets.zero,

              onPressed: clearSearch,
            ),
          ),

          suffixIconConstraints: const BoxConstraints.tightFor(
            width: 28,
            height: searchHeight,
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),

            borderSide: BorderSide(color: colors.border, width: 1),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),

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
                final width = 40.0 + (searchWidth - 40.0) * progress;

                final fieldOpacity = const Interval(
                  0.15,
                  0.85,
                  curve: Curves.easeInOut,
                ).transform(progress);

                return SizedBox(
                  width: width,
                  height: searchHeight,

                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),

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

            // ═════════════════════════════
            // SCROLLABLE LIST AREA
            // ═════════════════════════════
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: visibleLists.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 90),

                            child: lists.isEmpty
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
                                bottomFadeHeight + 16,
                              ),

                              itemCount: visibleLists.length,

                              // Preserve card identity.
                              findChildIndexCallback: (key) {
                                if (key is ValueKey<int>) {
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
                                  key: ValueKey<int>(list.id),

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

                  // BOTTOM GRADIENT AND BLUR
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: bottomFadeHeight,

                    child: BottomBlur(),
                  ),

                  // FLOATING ADD LIST BUTTON
                  Positioned(
                    right: 20,
                    bottom: bottomToolbarMargin,

                    child: TapRegion(
                      groupId: _selectionGroup,

                      onTapOutside: (_) {
                        clearSelection();
                      },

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

// ═══════════════════════════════════════
// PROGRESSIVE BLUR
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
// EMPTY SEARCH RESULTS
// ═══════════════════════════════════════

class SearchEmptyState extends StatelessWidget {
  final SearchMode mode;

  const SearchEmptyState({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    final String title;

    switch (mode) {
      case SearchMode.list:
        title = 'No lists found';
        break;

      case SearchMode.item:
        title = 'No items found';
        break;

      case SearchMode.description:
        title = 'No descriptions found';
        break;
    }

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
                Icons.search_off_rounded,
                size: 38,
                color: colors.muted,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              title,
              textAlign: TextAlign.center,

              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Try a different search.',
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

          tapTargetSize: MaterialTapTargetSize.shrinkWrap,

          disabledForegroundColor: colors.muted.withValues(alpha: 0.45),

          disabledBackgroundColor: colors.softGrey,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              size >= 50
                  ? 16
                  : size <= 28
                  ? 8
                  : 11,
            ),
          ),
        ),

        icon: Icon(
          icon,

          size: size >= 50
              ? 27
              : size >= 40
              ? 22
              : size <= 28
              ? 16
              : 18,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// LIST CARD
// ═══════════════════════════════════════

class ListCard extends StatefulWidget {
  final MyList list;
  final bool selected;

  final ListSearch search;

  final VoidCallback onSelect;
  final VoidCallback onRename;
  final VoidCallback onAddItem;
  final VoidCallback onDeleteList;

  final ValueChanged<int> onEditItem;
  final ValueChanged<int> onRemoveItem;

  const ListCard({
    super.key,
    required this.list,
    required this.selected,
    required this.search,
    required this.onSelect,
    required this.onRename,
    required this.onAddItem,
    required this.onDeleteList,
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

    widget.onSelect();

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

    final backgroundColor = searchMatched
        ? colors.searchHighlight
        : itemSelected
        ? colors.softGrey
        : Colors.transparent;

    return TapRegion(
      key: ObjectKey(item),

      onTapOutside: itemSelected ? (_) => clearItemSelection() : null,

      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),

        child: Ink(
          decoration: BoxDecoration(
            color: backgroundColor,

            borderRadius: BorderRadius.circular(8),

            border: Border.all(
              color: itemSelected ? colors.selectedBorder : Colors.transparent,
            ),
          ),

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
              widget.onSelect();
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

                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,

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

                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,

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
                          tooltip: 'Edit item',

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
                          tooltip: 'Remove item',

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

  Widget buildHeader() {
    final colors = AppColors.of(context);
    final list = widget.list;

    return Row(
      children: [
        // LIST TITLE AND ITEM COUNT

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                list.title,

                maxLines: 1,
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

              ActionButton(
                icon: Icons.edit_outlined,
                tooltip: 'Rename list',

                color: colors.ink,
                backgroundColor: colors.softGrey,

                onPressed: widget.onRename,
              ),

              const SizedBox(width: 6),

              // 2. ADD ITEM
              ActionButton(
                icon: Icons.add_rounded,
                tooltip: 'Add item',

                color: colors.ink,
                backgroundColor: colors.softGrey,

                onPressed: widget.onAddItem,
              ),

              const SizedBox(width: 6),

              // 3. DELETE LIST
              ActionButton(
                icon: Icons.close_rounded,
                tooltip: 'Delete list',

                color: colors.danger,
                backgroundColor: colors.dangerBackground,

                onPressed: widget.onDeleteList,
              ),
            ],
          ),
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
              'No items yet',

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

    final item = widget.list.items[previewItemCount];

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
      padding: const EdgeInsets.only(top: 2, bottom: 4),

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
                '+ $hiddenCount more '
                '${hiddenCount == 1 ? 'item' : 'items'}',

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

    final bool hasSearchMatches =
        widget.search.isItemSearch && list.items.any(widget.search.matchesItem);

    // Expand when manually selected OR
    // when an item search matches this list.

    final bool expanded = widget.selected || hasSearchMatches;

    final previewCount = list.items.length < previewItemCount
        ? list.items.length
        : previewItemCount;

    final hiddenCount = list.items.length - previewCount;

    final hasHiddenItems = hiddenCount > 0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,

      child: GestureDetector(
        behavior: HitTestBehavior.opaque,

        onTap: () {
          clearItemSelection();
          widget.onSelect();
        },

        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: expanded ? 1.0 : 0.0),

          duration: listFocusDuration,
          curve: Curves.easeInOutCubic,

          builder: (context, progress, child) {
            final previewProgress = 1.0 - progress;

            return AnimatedContainer(
              duration: animationDuration,
              curve: Curves.easeInOutCubic,

              constraints: const BoxConstraints(minHeight: 250),

              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(16),

                border: Border.all(
                  color: widget.selected
                      ? colors.selectedBorder
                      : colors.border,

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

                  buildHeader(),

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

                            for (int index = 0; index < previewCount; index++)
                              buildItem(index),

                            // EXTRA ITEMS
                            // Expand and collapse smoothly.
                            if (hasHiddenItems)
                              animatedSection(
                                progress: progress,
                                interactive: expanded,

                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    for (
                                      int index = previewCount;
                                      index < list.items.length;
                                      index++
                                    )
                                      buildItem(index),
                                  ],
                                ),
                              ),

                            // FIFTH ITEM PREVIEW
                            if (hasHiddenItems)
                              animatedSection(
                                progress: previewProgress,
                                interactive: false,

                                child: buildFifthItemPreview(),
                              ),
                          ],
                        ),

                        // GRADUAL PREVIEW BLUR
                        if (hasHiddenItems && previewProgress > 0)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: cardFadeHeight,

                            child: Opacity(
                              opacity: previewProgress,

                              child: ProgressiveFade(color: colors.card),
                            ),
                          ),
                      ],
                    ),

                  // HIDDEN ITEM INDICATOR
                  if (hasHiddenItems)
                    animatedSection(
                      progress: previewProgress,
                      interactive: false,

                      child: buildHiddenIndicator(hiddenCount),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// APP GUIDE
// ═══════════════════════════════════════

class AppGuide extends StatelessWidget {
  const AppGuide({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'App Guide',

          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: colors.ink,
          ),
        ),

        const SizedBox(height: 14),

        Container(
          width: double.infinity,

          padding: const EdgeInsets.all(16),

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
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // LIST MANAGEMENT

              const GuideEntry(
                icon: Icons.format_list_bulleted_rounded,
                title: 'Managing lists',
                description:
                    'Press + to create a list. Select a list '
                    'to expand it, rename it, add items or '
                    'delete it. Press outside to collapse it.',
              ),

              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),

              // ITEM MANAGEMENT
              const GuideEntry(
                icon: Icons.touch_app_outlined,
                title: 'Managing items',
                description:
                    'Add items using the + inside a selected '
                    'list. Press and hold an item to edit '
                    'or delete it.',
              ),

              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),

              // SEARCH
              const GuideEntry(
                icon: Icons.search_rounded,
                title: 'Searching',
                description:
                    'Press the search button to find lists '
                    'by name. Use the commands below to '
                    'search their contents.',
              ),

              const SizedBox(height: 12),

              // SEARCH COMMANDS
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(12),

                decoration: BoxDecoration(
                  color: colors.softGrey,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    buildCommand(
                      context,
                      command: 'item:',
                      description: 'Search item titles',
                      example: 'item:milk',
                    ),

                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),

                    buildCommand(
                      context,
                      command: 'desc:',
                      description: 'Search descriptions',
                      example: 'desc:500 grams',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Matching lists expand automatically and '
                'matching items are highlighted. Press '
                'outside the search field to close it.',

                style: TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // SEARCH COMMAND EXAMPLE

  Widget buildCommand(
    BuildContext context, {
    required String command,
    required String description,
    required String example,
  }) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,

          crossAxisAlignment: WrapCrossAlignment.center,

          children: [
            Text(
              command,

              style: TextStyle(
                fontSize: 13,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),

            Text(
              description,

              style: TextStyle(fontSize: 12, color: colors.ink),
            ),
          ],
        ),

        const SizedBox(height: 4),

        Text(
          'Example: $example',

          style: TextStyle(fontSize: 11, color: colors.muted),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════
// GUIDE ENTRY
// ═══════════════════════════════════════

class GuideEntry extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const GuideEntry({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Container(
          width: 36,
          height: 36,

          decoration: BoxDecoration(
            color: colors.softGrey,
            borderRadius: BorderRadius.circular(10),
          ),

          child: Icon(icon, size: 20, color: colors.ink),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Text(
                title,

                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                description,

                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
