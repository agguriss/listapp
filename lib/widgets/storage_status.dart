part of '../main.dart';

class StorageStatusCard extends StatelessWidget {
  final LocalRepository repository;
  final Widget? footer;
  const StorageStatusCard({super.key, required this.repository, this.footer});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ValueListenableBuilder<SaveStatus>(
      valueListenable: repository.status,
      builder: (context, status, child) {
        final failed = status == SaveStatus.failed;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            border: Border.all(color: failed ? colors.danger : colors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(failed ? Icons.error_outline : Icons.storage_rounded,
                      size: 22 * buttonScale, color: failed ? colors.danger : colors.ink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      switch (status) {
                        SaveStatus.saved => 'Saved on this device',
                        SaveStatus.saving => 'Saving changes…',
                        SaveStatus.failed => 'Changes not saved',
                      },
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                          color: failed ? colors.danger : colors.ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                failed
                    ? 'Keep the app open and retry to protect your latest edits.'
                    : 'Lists, items and appearance are stored locally. Cloud sync is not connected yet.',
                style: TextStyle(fontSize: 12, height: 1.4, color: colors.muted),
              ),
              if (failed)
                TextButton(onPressed: () { repository.retry(); }, child: const Text('Retry save')),
              if (footer != null) ...[
                const SizedBox(height: 8),
                Divider(height: 1, thickness: 1, color: colors.border),
                const SizedBox(height: 4),
                footer!,
              ],
            ],
          ),
        );
      },
    );
  }
}

class StorageErrorBanner extends StatelessWidget {
  final LocalRepository repository;
  const StorageErrorBanner({super.key, required this.repository});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ValueListenableBuilder<SaveStatus>(
      valueListenable: repository.status,
      builder: (context, status, child) {
        if (status != SaveStatus.failed) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Material(
            color: colors.dangerBackground,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text('Changes not saved',
                    style: TextStyle(color: colors.danger, fontSize: 12))),
                  TextButton(onPressed: () { repository.retry(); }, child: const Text('Retry')),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
