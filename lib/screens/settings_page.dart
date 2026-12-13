part of '../main.dart';

class SettingsPage extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeMode;

  final LocalRepository repository;

  const SettingsPage({super.key, required this.themeMode, required this.repository});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ScrollController _scrollController = isDesktop
      ? SmoothScrollController(scrollDuration: settingsScrollDuration)
      : ScrollController();

  bool _exporting = false;

  Future<void> _downloadBackup() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final backup = createBackup(widget.repository);
      final result = await FilePicker.saveFile(
        fileName: backup.fileName,
        bytes: backup.bytes,
        mimeType: 'application/json',
        dialogTitle: 'Save backup',
      );
      if (!mounted) return;
      if (kIsWeb || result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(kIsWeb
              ? 'Backup download requested. Check Downloads or Files.'
              : 'Backup saved.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not export backup. Please try again.'),
        ));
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
        child: ListView(
          controller: _scrollController,
          physics: isMobile ? const BouncingScrollPhysics() : null,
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
                    valueListenable: widget.themeMode,

                    builder: (context, mode, child) {
                      return Column(
                        children: [
                          ThemeOption(
                            title: 'Light',
                            subtitle: 'Always use light mode',
                            icon: Icons.light_mode_outlined,
                            selected: mode == ThemeMode.light,

                            onTap: () {
                              widget.themeMode.value = ThemeMode.light;
                            },
                          ),

                          ThemeOption(
                            title: 'Dark',
                            subtitle: 'Always use dark mode',
                            icon: Icons.dark_mode_outlined,
                            selected: mode == ThemeMode.dark,

                            onTap: () {
                              widget.themeMode.value = ThemeMode.dark;
                            },
                          ),

                          ThemeOption(
                            title: 'System',
                            subtitle: 'Follow device settings',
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
              'Choose how $appName looks on your device.',

              style: TextStyle(color: colors.muted, fontSize: 12),
            ),
            const SizedBox(height: 28),

            Text(
              'Storage',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600,
                  letterSpacing: -0.5, color: colors.ink),
            ),
            const SizedBox(height: 14),
            StorageStatusCard(
              repository: widget.repository,
              footer: ListTile(
                contentPadding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: Icon(Icons.download_rounded, color: colors.ink),
                title: Text('Download Backup',
                    style: TextStyle(color: colors.ink, fontWeight: FontWeight.w500)),
                subtitle: Text('Save all lists and settings as JSON',
                    style: TextStyle(color: colors.muted, fontSize: 12)),
                trailing: _exporting
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(Icons.chevron_right_rounded, color: colors.muted),
                onTap: _exporting ? null : _downloadBackup,
              ),
            ),
            const SizedBox(height: 28),
            const AppGuide(),

            const SizedBox(height: 28),

            // APPLICATION INFORMATION

            Text(
              'Info',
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
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.person_outline_rounded,
                      color: colors.muted,
                      size: 22 * buttonScale,
                    ),
                    title: Text(
                      'Developer',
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
                      'Version',
                      style: TextStyle(fontSize: 14, color: colors.ink),
                    ),
                    trailing: Text(
                      'indev',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.muted,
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
