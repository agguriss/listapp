part of '../main.dart';

class AppGuide extends StatelessWidget {
  const AppGuide({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          tr(context, 'App Guide'),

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

              GuideEntry(
                icon: Icons.format_list_bulleted_rounded,
                title: tr(context, 'Managing lists'),
                description: tr(
                  context,
                  'Press + to create a list. Select a list to expand it, rename it, add items or delete it. Press outside to collapse it.',
                ),
              ),

              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),

              // ITEM MANAGEMENT
              GuideEntry(
                icon: Icons.touch_app_outlined,
                title: tr(context, 'Managing items'),
                description: tr(
                  context,
                  'Add items using the + inside a selected list. Press and hold an item to edit or delete it. Group, list and item names support 100 characters and descriptions support 500 characters, including line breaks.',
                ),
              ),

              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 14),

              // SEARCH
              GuideEntry(
                icon: Icons.search_rounded,
                title: tr(context, 'Searching'),
                description: tr(
                  context,
                  'Search groups, lists, items and descriptions together. Results are grouped in that order. Item matches show only the matching item and its location. Search covers all groups on Home and the current group on group pages. Closing the search field keeps the results; clear the query to return to all lists.',
                ),
              ),
            ],
          ),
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
