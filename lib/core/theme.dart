part of '../main.dart';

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

final ThemeData _lightTheme = _buildTheme(false);
final ThemeData _darkTheme = _buildTheme(true);

ThemeData createTheme(bool dark) => dark ? _darkTheme : _lightTheme;

ThemeData _buildTheme(bool dark) {
  final colors = dark ? AppColors.dark : AppColors.light;

  final brightness = dark ? Brightness.dark : Brightness.light;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: colors.background,

    fontFamily: 'JetBrainsMono',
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

    // More comfortable dialog button targets on mobile.
    textButtonTheme: isMobile
        ? TextButtonThemeData(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          )
        : null,
    filledButtonTheme: isMobile
        ? FilledButtonThemeData(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
          )
        : null,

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
