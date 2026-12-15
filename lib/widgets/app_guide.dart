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
                  'Add items using the + inside a selected list. Press and hold an item to edit or delete it.',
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
                  'Press the search button to find lists by name. Use the commands below to search their contents.',
                ),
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
                      description: tr(context, 'Search item titles'),
                      example: 'item:milk',
                    ),

                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),

                    buildCommand(
                      context,
                      command: 'desc:',
                      description: tr(context, 'Search descriptions'),
                      example: 'desc:500 grams',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Text(
                tr(
                  context,
                  'Matching lists expand automatically and matching items are highlighted. Press outside the search field to close it.',
                ),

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
          greek(context) ? 'Παράδειγμα: $example' : 'Example: $example',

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
