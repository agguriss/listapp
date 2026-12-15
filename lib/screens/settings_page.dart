part of '../main.dart';

class SettingsPage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<String> language;

  final LocalRepository repository;

  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.language,
    required this.repository,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ScrollController _scrollController = isDesktop
      ? SmoothScrollController(scrollDuration: settingsScrollDuration)
      : ScrollController();

  bool _exporting = false;
  double _swipeDistance = 0;

  Future<void> _showPatchNotes() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (context) {
        final colors = AppColors.of(context);
        final size = MediaQuery.sizeOf(context);
        return Dialog(
          backgroundColor: colors.card,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SizedBox(
            width: size.width * 0.90 > 460 ? 460 : size.width * 0.90,
            height: size.height * 0.50,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(context, 'Patch notes'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: tr(context, 'Close'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(right: 8),
                      children: [
                        Text(
                          kIsWeb
                              ? 'w-1.0-beta · 2026-12-13'
                              : '1.0-beta · 2026-12-13',
                          style: TextStyle(color: colors.muted),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tr(context, 'Latest changes'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final note in [
                          tr(
                            context,
                            'Optional descriptions for lists and items.',
                          ),
                          tr(
                            context,
                            'Edit and delete items with a long press.',
                          ),
                          tr(
                            context,
                            'Search list names, item titles and descriptions.',
                          ),
                          tr(context, 'Local storage and JSON backup export.'),
                          tr(
                            context,
                            'Installable web app with offline startup.',
                          ),
                          tr(context, 'English and Greek interface.'),
                          tr(context, 'Light and dark themes.'),
                          tr(context, 'Swipe right to return from Settings.'),
                          tr(context, 'Patch notes available offline.'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              '• ${tr(context, note)}',
                              style: TextStyle(color: colors.ink),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _downloadBackup() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final backup = createBackup(widget.repository);
      final result = await FilePicker.saveFile(
        fileName: backup.fileName,
        bytes: backup.bytes,
        mimeType: 'application/json',
        dialogTitle: tr(context, 'Save backup'),
      );
      if (!mounted) return;
      if (kIsWeb || result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              kIsWeb
                  ? tr(
                      context,
                      'Backup download requested. Check Downloads or Files.',
                    )
                  : tr(context, 'Backup saved.'),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(context, 'Could not export backup. Please try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,

      appBar: AppBar(
        title: Text(
          tr(context, 'Settings'),

          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),

        leading: IconButton(
          tooltip: tr(context, 'Back'),
          icon: Icon(Icons.arrow_back_rounded, size: 24 * buttonScale),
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
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: isMobile ? (_) => _swipeDistance = 0 : null,
          onHorizontalDragUpdate: isMobile
              ? (details) {
                  _swipeDistance += details.delta.dx;
                }
              : null,
          onHorizontalDragEnd: isMobile
              ? (details) {
                  if (_swipeDistance > 75 ||
                      (_swipeDistance > 25 &&
                          (details.primaryVelocity ?? 0) > 500)) {
                    Navigator.maybePop(context);
                  }
                  _swipeDistance = 0;
                }
              : null,
          child: Stack(
            children: [
              ListView(
                controller: _scrollController,
                physics: isMobile ? const BouncingScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),

                children: [
                  Text(
                    tr(context, 'Appearance'),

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
                                tr(context, 'Theme'),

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
                          valueListenable: widget.themeMode,

                          builder: (context, mode, child) {
                            return Column(
                              children: [
                                ThemeOption(
                                  title: tr(context, 'Light'),
                                  subtitle: tr(
                                    context,
                                    'Always use light mode',
                                  ),
                                  icon: Icons.light_mode_outlined,
                                  selected: mode == ThemeMode.light,

                                  onTap: () {
                                    widget.themeMode.value = ThemeMode.light;
                                  },
                                ),

                                ThemeOption(
                                  title: tr(context, 'Dark'),
                                  subtitle: tr(context, 'Always use dark mode'),
                                  icon: Icons.dark_mode_outlined,
                                  selected: mode == ThemeMode.dark,

                                  onTap: () {
                                    widget.themeMode.value = ThemeMode.dark;
                                  },
                                ),

                                ThemeOption(
                                  title: tr(context, 'System'),
                                  subtitle: tr(
                                    context,
                                    'Follow device settings',
                                  ),
                                  icon: Icons.devices_outlined,
                                  selected: mode == ThemeMode.system,

                                  onTap: () {
                                    widget.themeMode.value = ThemeMode.system;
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
                    tr(
                      context,
                      'Choose how Phil\'s Lists looks on your device.',
                    ),

                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    tr(context, 'Language'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: ValueListenableBuilder<String>(
                        valueListenable: widget.language,
                        builder: (context, value, _) => Column(
                          children: [
                            for (final option in const ['en', 'el', 'system'])
                              ListTile(
                                title: Text(
                                  option == 'en'
                                      ? 'English'
                                      : option == 'el'
                                      ? 'Ελληνικά'
                                      : tr(context, 'System default'),
                                ),
                                trailing: Icon(
                                  option == value
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: colors.ink,
                                ),
                                onTap: () => widget.language.value = option,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    tr(context, 'Storage'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StorageStatusCard(
                    repository: widget.repository,
                    footer: ListTile(
                      contentPadding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(Icons.download_rounded, color: colors.ink),
                      title: Text(
                        tr(context, 'Download Backup'),
                        style: TextStyle(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        tr(context, 'Save all lists and settings as JSON'),
                        style: TextStyle(color: colors.muted, fontSize: 12),
                      ),
                      trailing: _exporting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.chevron_right_rounded,
                              color: colors.muted,
                            ),
                      onTap: _exporting ? null : _downloadBackup,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const AppGuide(),

                  const SizedBox(height: 28),

                  // APPLICATION INFORMATION
                  Text(
                    tr(context, 'Info'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      color: colors.ink,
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
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.person_outline_rounded,
                              color: colors.muted,
                              size: 22 * buttonScale,
                            ),
                            title: Text(
                              tr(context, 'Developer'),
                              style: TextStyle(fontSize: 14, color: colors.ink),
                            ),
                            trailing: Text(
                              'Phil Kaye',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: colors.muted,
                              ),
                            ),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Icon(
                              Icons.info_outline_rounded,
                              color: colors.muted,
                              size: 22 * buttonScale,
                            ),
                            title: Text(
                              tr(context, 'Version'),
                              style: TextStyle(fontSize: 14, color: colors.ink),
                            ),
                            trailing: Text(
                              kIsWeb ? 'w-1.0-beta' : '1.0-beta',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: colors.muted,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: 10,
                                bottom: 6,
                              ),
                              child: TextButton(
                                onPressed: _showPatchNotes,
                                child: Text(
                                  tr(context, 'See patch notes'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
