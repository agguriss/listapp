part of '../main.dart';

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
              tr(context, 'No lists yet'),

              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              tr(context, 'Press + below to create your first list.'),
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
        title = tr(context, 'No lists found');
        break;

      case SearchMode.item:
        title = tr(context, 'No items found');
        break;

      case SearchMode.description:
        title = tr(context, 'No descriptions found');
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
              tr(context, 'Try a different search.'),
              textAlign: TextAlign.center,

              style: TextStyle(fontSize: 13, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
