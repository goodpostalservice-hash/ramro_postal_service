import 'package:flutter/material.dart';

import '../design_system/design_system.dart';
import '../models/data_snapshot.dart';

class DataFreshnessNotice<T> extends StatelessWidget {
  const DataFreshnessNotice({super.key, required this.snapshot, this.onRetry});

  final DataSnapshot<T>? snapshot;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final value = snapshot;
    if (value == null || !value.isStale) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: AppSpacing.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.semantic.warningContainer,
          borderRadius: AppRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 18,
              color: context.semantic.onWarningContainer,
            ),
            AppSpacing.horizontalGapSm,
            Expanded(
              child: Text(
                'Showing saved data from ${_age(value.fetchedAt)}.',
                style: context.textStyles.bodySmall?.copyWith(
                  color: context.semantic.onWarningContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: context.semantic.onWarningContainer,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }

  String _age(DateTime fetchedAt) {
    final age = DateTime.now().difference(fetchedAt);
    if (age.isNegative || age.inMinutes < 1) return 'just now';
    if (age.inMinutes < 60) return '${age.inMinutes} min ago';
    if (age.inHours < 24) return '${age.inHours} hr ago';
    if (age.inDays < 7) {
      return '${age.inDays} day${age.inDays == 1 ? '' : 's'} ago';
    }
    return '${fetchedAt.day}/${fetchedAt.month}/${fetchedAt.year}';
  }
}
