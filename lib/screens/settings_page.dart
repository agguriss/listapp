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
  final ScrollController _scrollController = useSmoothWheel
      ? SmoothScrollController(scrollDuration: settingsScrollDuration)
      : ScrollController();

  bool _exporting = false;
  double _swipeDistance = 0;

  Future<void> _openDeveloperProfile() async {
    final uri = Uri.parse('https://github.com/fekarl');
    final modes = kIsWeb
        ? [LaunchMode.platformDefault]
        : [
            LaunchMode.externalApplication,
            LaunchMode.platformDefault,
            LaunchMode.inAppWebView,
          ];
    for (final mode in modes) {
      try {
        if (await launchUrl(uri, mode: mode, webOnlyWindowName: '_blank')) {
          return;
        }
      } catch (error) {
        debugPrint('Developer profile ($mode): $error');
      }
      if (!mounted) return;
    }
    if (!mounted) return;
    _transferNotice(
      _transferText(
        'Could not open developer profile.',
        'Δεν ήταν δυνατό το άνοιγμα του προφίλ.',
      ),
    );
  }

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
                    child: _PatchNotesScroll(
                      padding: const EdgeInsets.only(right: 8),
                      children: [
                        Text(
                          kIsWeb
                              ? 'w-1.2-beta · 2026-12-18'
                              : '1.2-beta · 2026-12-18',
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
                            'Unified search for groups, lists, items and descriptions, with individual results and category counters.',
                          ),
                          tr(
                            context,
                            'Search no longer requires item or description prefixes.',
                          ),
                          tr(
                            context,
                            'Import conflicts for lists and groups: replace, keep both or skip.',
                          ),
                          tr(
                            context,
                            'Persistent duplicate indicators are excluded from JSON exports.',
                          ),
                          tr(
                            context,
                            'Headers support 100 characters and descriptions support 500 characters, with multiline notes.',
                          ),
                          tr(
                            context,
                            'Full-width list descriptions below header controls.',
                          ),
                          tr(
                            context,
                            'Multiple lists can remain expanded; scrolling and outside taps no longer collapse them.',
                          ),
                          tr(
                            context,
                            'Tap a list header to expand or collapse it, or tap the more-items indicator to expand it.',
                          ),
                          tr(
                            context,
                            'Animated expand and collapse arrows on list headers.',
                          ),
                          tr(
                            context,
                            'Updated search instructions in the English and Greek app guide.',
                          ),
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

  String _transferText(String en, String el) => greek(context) ? el : en;

  void _transferNotice(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<Set<String>?> _chooseTransferLists(
    List<MyList> lists,
    List<ListGroup> groups, {
    required bool importing,
  }) {
    final chosen = lists.map((list) => list.id).toSet();
    final groupNames = {
      for (final group in groups) group.id: group.displayTitle,
    };
    final title = importing
        ? _transferText('Import lists', 'Εισαγωγή λιστών')
        : _transferText('Export lists', 'Εξαγωγή λιστών');
    return showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          final colors = AppColors.of(context);
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 440,
              height: MediaQuery.sizeOf(context).height * 0.42,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    importing
                        ? _transferText(
                            'Import selected lists as new copies. Existing lists stay unchanged.',
                            'Εισαγωγή επιλεγμένων λιστών ως νέα αντίγραφα. Οι υπάρχουσες λίστες παραμένουν ανέπαφες.',
                          )
                        : _transferText(
                            'Select the lists to include in one JSON file.',
                            'Επιλέξτε τις λίστες για ένα αρχείο JSON.',
                          ),
                    style: TextStyle(fontSize: 12, color: colors.muted),
                  ),
                  Row(
                    children: [
                      Expanded(child: Text('${chosen.length}/${lists.length}')),
                      TextButton(
                        onPressed: () => update(() {
                          if (chosen.length == lists.length) {
                            chosen.clear();
                          } else {
                            chosen.addAll(lists.map((list) => list.id));
                          }
                        }),
                        child: Text(
                          chosen.length == lists.length
                              ? _transferText('Clear all', 'Αποεπιλογή όλων')
                              : _transferText('Select all', 'Επιλογή όλων'),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      itemCount: lists.length,
                      itemBuilder: (context, index) {
                        final list = lists[index];
                        final groupName = groupNames[list.groupId];
                        final location =
                            groupName ??
                            _transferText('My Lists', 'Οι λίστες μου');
                        return CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: chosen.contains(list.id),
                          title: Text(
                            list.displayTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '$location · ${list.items.length} ${_transferText('items', 'στοιχεία')}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onChanged: (value) => update(() {
                            if (value == true) {
                              chosen.add(list.id);
                            } else {
                              chosen.remove(list.id);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(tr(context, 'Cancel')),
              ),
              TextButton(
                onPressed: chosen.isEmpty
                    ? null
                    : () =>
                          Navigator.pop(dialogContext, Set<String>.of(chosen)),
                child: Text(
                  importing
                      ? _transferText('Import', 'Εισαγωγή')
                      : _transferText('Export', 'Εξαγωγή'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteAllData() async {
    if (_exporting) return;
    final repo = widget.repository;
    if (repo.lists.isEmpty && repo.groups.isEmpty) {
      _transferNotice(
        _transferText(
          'No data to delete.',
          'Δεν υπάρχουν δεδομένα για διαγραφή.',
        ),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final exportFirst = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            _transferText('Delete all data?', 'Διαγραφή όλων των δεδομένων;'),
          ),
          content: Text(
            _transferText(
              'All lists, items, descriptions and groups will be permanently removed from this workspace. Export a full JSON backup first?',
              'Όλες οι λίστες, τα στοιχεία, οι περιγραφές και οι ομάδες θα διαγραφούν οριστικά από αυτόν τον χώρο εργασίας. Θέλετε πρώτα να εξαγάγετε πλήρες αντίγραφο JSON;',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr(context, 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(_transferText('Skip export', 'Χωρίς εξαγωγή')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(_transferText('Export first', 'Εξαγωγή πρώτα')),
            ),
          ],
        ),
      );
      if (!mounted || exportFirst == null) return;
      if (exportFirst) {
        final backup = createBackup(repo);
        if (backup.bytes.length > maxListTransferBytes) {
          _transferNotice(
            _transferText(
              'Full backup exceeds the import limit. Delete cancelled. Export smaller batches first.',
              'Το πλήρες αντίγραφο υπερβαίνει το όριο εισαγωγής. Η διαγραφή ακυρώθηκε. Εξαγάγετε πρώτα μικρότερες ομάδες λιστών.',
            ),
          );
          return;
        }
        final result = await FilePicker.saveFile(
          fileName: backup.fileName,
          bytes: backup.bytes,
          mimeType: 'application/json',
          dialogTitle: _transferText(
            'Export full backup',
            'Εξαγωγή πλήρους αντιγράφου',
          ),
        );
        if (!mounted) return;
        if (!kIsWeb && (result == null || result.toString().isEmpty)) {
          _transferNotice(
            _transferText(
              'Export cancelled. Nothing deleted.',
              'Η εξαγωγή ακυρώθηκε. Δεν διαγράφηκε τίποτα.',
            ),
          );
          return;
        }
      }
      const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final random = deleteConfirmationMath.Random.secure();
      final code =
          'DELETE-${List.generate(6, (_) => alphabet[random.nextInt(alphabet.length)]).join()}';
      String typed = '';
      bool deleting = false;
      bool failed = false;
      final deleted = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) {
            final danger = Theme.of(context).colorScheme.error;
            return PopScope(
              canPop: !deleting,
              child: AlertDialog(
                scrollable: true,
                title: Text(
                  _transferText('Confirm deletion', 'Επιβεβαίωση διαγραφής'),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (exportFirst && kIsWeb)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _transferText(
                            'Check Downloads or Files and verify your backup before continuing.',
                            'Ελέγξτε τις Λήψεις ή τα Αρχεία και βεβαιωθείτε ότι αποθηκεύτηκε το αντίγραφο πριν συνεχίσετε.',
                          ),
                        ),
                      ),
                    Text(
                      _transferText(
                        'Type the following code exactly. This cannot be undone.',
                        'Πληκτρολογήστε ακριβώς τον παρακάτω κωδικό. Η ενέργεια δεν αναιρείται.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      code,
                      style: TextStyle(
                        color: danger,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      enabled: !deleting,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(fontSize: 16),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        labelText: _transferText(
                          'Confirmation code',
                          'Κωδικός επιβεβαίωσης',
                        ),
                      ),
                      onChanged: (value) => update(() {
                        typed = value;
                        failed = false;
                      }),
                    ),
                    if (deleting) const LinearProgressIndicator(),
                    if (failed)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _transferText(
                            'Deletion could not be saved. Data restored in memory. Cancel and check Storage.',
                            'Η διαγραφή δεν αποθηκεύτηκε. Τα δεδομένα επανήλθαν στη μνήμη. Ακυρώστε και ελέγξτε την αποθήκευση.',
                          ),
                          style: TextStyle(color: danger),
                        ),
                      ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: deleting
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: Text(tr(context, 'Cancel')),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: danger,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                    ),
                    onPressed: deleting || typed != code
                        ? null
                        : () async {
                            if (deleting || typed != code) return;
                            update(() {
                              deleting = true;
                              failed = false;
                            });
                            final success = await repo.deleteAllListData();
                            if (!dialogContext.mounted) return;
                            if (success) {
                              Navigator.pop(dialogContext, true);
                            } else {
                              update(() {
                                deleting = false;
                                failed = true;
                              });
                            }
                          },
                    child: Text(
                      _transferText('Delete everything', 'Διαγραφή όλων'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
      if (mounted && deleted == true) {
        _transferNotice(
          _transferText(
            'All lists and groups deleted.',
            'Όλες οι λίστες και οι ομάδες διαγράφηκαν.',
          ),
        );
      }
    } catch (_) {
      if (mounted)
        _transferNotice(
          _transferText(
            'Could not complete the operation.',
            'Η ενέργεια δεν ολοκληρώθηκε.',
          ),
        );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportLists() async {
    if (_exporting) return;
    if (widget.repository.lists.isEmpty) {
      _transferNotice(
        _transferText(
          'No lists to export.',
          'Δεν υπάρχουν λίστες για εξαγωγή.',
        ),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      final selected = await _chooseTransferLists(
        widget.repository.lists,
        widget.repository.groups,
        importing: false,
      );
      if (!mounted || selected == null) return;
      final export = createListExport(widget.repository, selected);
      final result = await FilePicker.saveFile(
        fileName: export.fileName,
        bytes: export.bytes,
        mimeType: 'application/json',
        dialogTitle: _transferText('Export lists', 'Εξαγωγή λιστών'),
      );
      if (!mounted) return;
      if (kIsWeb || result != null) {
        _transferNotice(
          kIsWeb
              ? _transferText(
                  'JSON download requested. Check Downloads or Files.',
                  'Η λήψη JSON ζητήθηκε. Ελέγξτε τις Λήψεις ή τα Αρχεία.',
                )
              : _transferText(
                  '${selected.length} lists exported.',
                  'Εξήχθησαν ${selected.length} λίστες.',
                ),
        );
      }
    } catch (_) {
      if (mounted)
        _transferNotice(
          _transferText(
            'Export failed. Try fewer lists or another location.',
            'Η εξαγωγή απέτυχε. Δοκιμάστε λιγότερες λίστες ή άλλη τοποθεσία.',
          ),
        );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<int?> _chooseImportConflict(
    String title,
    bool isGroup,
    List<String> candidates,
  ) async {
    if (!mounted) return null;
    return showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_transferText('Duplicate: $title', 'Διπλότυπο: $title')),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              isGroup
                  ? _transferText(
                      'Replace deletes ALL existing lists in the chosen group, including those not selected for import.',
                      'Η αντικατάσταση διαγράφει ΟΛΕΣ τις υπάρχουσες λίστες της ομάδας, ακόμη και όσες δεν επιλέχθηκαν για εισαγωγή.',
                    )
                  : _transferText(
                      'Replace removes the existing list contents.',
                      'Η αντικατάσταση διαγράφει το υπάρχον περιεχόμενο της λίστας.',
                    ),
            ),
          ),
          for (var i = 0; i < candidates.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, i),
              child: Text(
                '${_transferText('Replace', 'Αντικατάσταση')}: ${candidates[i]}',
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, -2),
            child: Text(_transferText('Keep both', 'Διατήρηση και των δύο')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, -1),
            child: Text(_transferText('Skip', 'Παράλειψη')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_transferText('Cancel import', 'Ακύρωση εισαγωγής')),
          ),
        ],
      ),
    );
  }

  Future<void> _importLists() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: _transferText('Import lists', 'Εισαγωγή λιστών'),
      );
      if (!mounted || file == null) return;

      final fileLength = await file.length();

      if (fileLength != null && fileLength > maxListTransferBytes) {
        throw const FormatException('File too large');
      }
      final transfer = decodeListTransfer(await file.readAsBytes());
      if (!mounted) return;
      if (transfer.lists.isEmpty) {
        _transferNotice(
          _transferText(
            'This file contains no lists.',
            'Το αρχείο δεν περιέχει λίστες.',
          ),
        );
        return;
      }
      final selected = await _chooseTransferLists(
        transfer.lists,
        transfer.groups,
        importing: true,
      );
      if (!mounted || selected == null) return;
      final count = await importWithConflicts(
        widget.repository,
        transfer,
        selected,
        _chooseImportConflict,
      );
      if (count == null || !mounted) return;
      await widget.repository.save();
      if (!mounted) return;
      _transferNotice(
        widget.repository.status.value == SaveStatus.saved
            ? _transferText(
                '$count lists imported.',
                'Εισήχθησαν $count λίστες.',
              )
            : _transferText(
                'Lists imported but not saved. Use Retry save; do not import again.',
                'Οι λίστες εισήχθησαν αλλά δεν αποθηκεύτηκαν. Πατήστε επανάληψη αποθήκευσης, όχι νέα εισαγωγή.',
              ),
      );
    } catch (_) {
      if (mounted)
        _transferNotice(
          _transferText(
            'Import failed. Choose a valid Phil\'s Lists JSON file (up to 20 MB).',
            'Η εισαγωγή απέτυχε. Επιλέξτε έγκυρο αρχείο JSON της εφαρμογής (έως 20 MB).',
          ),
        );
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
                    footer: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.upload_file_rounded,
                            color: colors.ink,
                          ),
                          title: Text(
                            _transferText('Import lists', 'Εισαγωγή λιστών'),
                            style: TextStyle(
                              color: colors.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            _transferText(
                              'Select lists from a JSON file',
                              'Επιλέξτε λίστες από αρχείο JSON',
                            ),
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.muted,
                          ),
                          onTap: _exporting ? null : _importLists,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.download_rounded,
                            color: colors.ink,
                          ),
                          title: Text(
                            _transferText('Export lists', 'Εξαγωγή λιστών'),
                            style: TextStyle(
                              color: colors.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            _transferText(
                              'Save selected lists as JSON',
                              'Αποθηκεύστε επιλεγμένες λίστες σε JSON',
                            ),
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.muted,
                          ),
                          onTap: _exporting ? null : _exportLists,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_forever_outlined,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            _transferText(
                              'Delete all data',
                              'Διαγραφή όλων των δεδομένων',
                            ),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            _transferText(
                              'Permanently remove every list and group',
                              'Οριστική διαγραφή όλων των λιστών και ομάδων',
                            ),
                            style: TextStyle(color: colors.muted, fontSize: 12),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colors.muted,
                          ),
                          onTap: _exporting ? null : _deleteAllData,
                        ),
                        if (_exporting)
                          const LinearProgressIndicator(minHeight: 2),
                      ],
                    ),
                  ),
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
                            onTap: _openDeveloperProfile,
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
                            onTap: _showPatchNotes,
                            trailing: Text(
                              kIsWeb ? 'w-1.2-beta' : '1.2-beta',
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
                              Icons.menu_book_outlined,
                              color: colors.muted,
                              size: 22 * buttonScale,
                            ),
                            title: Text(
                              tr(context, 'App Guide'),
                              style: TextStyle(fontSize: 14, color: colors.ink),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: colors.muted,
                            ),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => const AppGuide(),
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

class _PatchNotesScroll extends StatefulWidget {
  final EdgeInsetsGeometry padding;
  final List<Widget> children;
  const _PatchNotesScroll({required this.padding, required this.children});

  @override
  State<_PatchNotesScroll> createState() => _PatchNotesScrollState();
}

class _PatchNotesScrollState extends State<_PatchNotesScroll> {
  final ScrollController _controller = useSmoothWheel
      ? SmoothScrollController()
      : ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    controller: _controller,
    padding: widget.padding,
    children: widget.children,
  );
}
