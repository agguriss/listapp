part of '../main.dart';

class AppGuide extends StatefulWidget {
  const AppGuide({super.key});

  @override
  State<AppGuide> createState() => _AppGuideState();
}

class _AppGuideState extends State<AppGuide> {
  double _swipeDistance = 0;
  final ScrollController _scrollController = useSmoothWheel
      ? SmoothScrollController()
      : ScrollController();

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
          tr(context, 'App Guide'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          tooltip: tr(context, 'Back'),
          icon: Icon(Icons.arrow_back_rounded, size: 24 * buttonScale),
          onPressed: () => Navigator.maybePop(context),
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
          onHorizontalDragCancel: isMobile
              ? () {
                  _swipeDistance = 0;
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
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(20),
            physics: isMobile ? const BouncingScrollPhysics() : null,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GuideEntry(
                      icon: Icons.format_list_bulleted_rounded,
                      title: tr(context, 'Managing lists'),
                      description: tr(
                        context,
                        'Use + to create a list. Tap its header to expand or collapse it, or tap + N more items to expand it. Multiple lists can stay open; scrolling and outside taps do not close them. Use the header buttons to rename, add items or delete a list.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.folder_outlined,
                      title: tr(context, 'Managing groups'),
                      description: tr(
                        context,
                        'Create groups from the + menu on Home. Tap a group to open its page. Use Move list or Move existing list here to organize lists. Deleting a group normally returns its lists to Home. Use Back or swipe right to return.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.touch_app_outlined,
                      title: tr(context, 'Managing items'),
                      description: tr(
                        context,
                        'Add items using + inside an expanded list. Press and hold an item to edit or delete it. Names support 100 characters and descriptions support 500 characters, including line breaks. Long text wraps; collapsed lists show a preview of up to three items.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.sort_rounded,
                      title: tr(context, 'Sorting'),
                      description: tr(
                        context,
                        'Cycle list sorting between added order, alphabetical order and item count. Sort items within each list by added order or alphabetically. Alphabetical sorting supports Greek, English and natural numeric order.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.search_rounded,
                      title: tr(context, 'Searching'),
                      description: tr(
                        context,
                        'Search groups, lists, items and descriptions together, in that order. Results show individual matches, their locations and category counts. Home searches all groups; a group page searches that group. Closing the search field retains results. Clear the query to return to the normal view.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.arrow_forward_rounded,
                      title: tr(context, 'Result navigation'),
                      description: tr(
                        context,
                        'Tap the arrow beside a search result to navigate to its location. The destination list opens if needed, scrolls to the match and highlights it once.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.import_export_rounded,
                      title: tr(context, 'Import and export'),
                      description: tr(
                        context,
                        'In Settings > Storage, select lists to import or export as JSON. Group membership is included. For duplicate names, choose Replace, Keep both or Skip. Replacing a group removes all its existing lists. Duplicate numbers are display identifiers and are not exported.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.storage_rounded,
                      title: tr(context, 'Storage and safety'),
                      description: tr(
                        context,
                        'Changes are saved locally. Cloud sync is not connected. Export regularly to keep a backup. Delete all data removes lists and groups after an export prompt and confirmation code.',
                      ),
                    ),

                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    GuideEntry(
                      icon: Icons.palette_outlined,
                      title: tr(context, 'Appearance and language'),
                      description: tr(
                        context,
                        'Choose light, dark or system theme and English or Greek in Settings. The web app can be installed and started offline after initial loading. Tap Version in Info to read patch notes.',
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
  }
}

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
