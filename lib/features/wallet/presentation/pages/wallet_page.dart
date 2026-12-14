import 'package:flutter/material.dart';

import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/widgets/data_freshness_notice.dart';
import '../../../../core/widgets/custom_app_widget.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_state.dart';
import '../controllers/wallet_controller.dart';

class WalletView extends GetView<WalletController> {
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: backAppBar("Wallet Details", context),
      body: Obx(() {
        final snapshot = controller.walletSnapshot.value;
        final error = controller.errorMessage.value;
        if (snapshot == null && error != null) {
          return ErrorState(
            title: 'Could not load your wallet',
            message: error,
            onRetry: controller.getWallet,
          );
        }
        if (snapshot == null) return const LoadingState();

        final wallet = controller.walletResult?.wallet;
        if (wallet == null) {
          return EmptyState(
            title: 'Wallet not available',
            message: 'No wallet has been created for this account yet.',
            icon: Icons.account_balance_wallet_outlined,
            actionLabel: 'Refresh',
            onAction: controller.getWallet,
            padding: AppSpacing.pageHorizontalPadding,
          );
        }
        return RefreshIndicator(
          onRefresh: controller.getWallet,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppSpacing.cardInsets,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (snapshot.isStale) ...[
                  DataFreshnessNotice(
                    snapshot: snapshot,
                    onRetry: controller.getWallet,
                  ),
                  AppSpacing.gapMd,
                ],
                // Main Balance Card
                Card(
                  child: Padding(
                    padding: AppSpacing.cardInsets,
                    child: Column(
                      children: [
                        Text(
                          'Available Balance',
                          style: theme.textTheme.labelLarge,
                        ),
                        AppSpacing.gapSm,
                        Text(
                          '${wallet.avilableTokens ?? 0}',
                          style: theme.textTheme.displayMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        AppSpacing.gapSm,
                        Divider(color: theme.colorScheme.outlineVariant),
                        AppSpacing.gapSm,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _TokenStat(
                              label: 'Used Tokens',
                              value: '${wallet.usedTokens ?? 0}',
                              theme: theme,
                            ),
                            _TokenStat(
                              label: 'Wallet ID',
                              value: '#${wallet.id ?? 'N/A'}',
                              theme: theme,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.gapLg,

                // Details Section
                Text('Account Information', style: theme.textTheme.titleMedium),
                AppSpacing.gapSm,
                Card(
                  child: Column(
                    children: [
                      _InfoTile(
                        label: 'User Type',
                        value: wallet.userType ?? 'Standard',
                        icon: Icons.person_outline,
                        theme: theme,
                      ),
                      _InfoTile(
                        label: 'User ID',
                        value: '${wallet.userId ?? 'N/A'}',
                        icon: Icons.fingerprint,
                        theme: theme,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _TokenStat extends StatelessWidget {
  final String label;
  final String value;
  final ThemeData theme;

  const _TokenStat({
    required this.label,
    required this.value,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final ThemeData theme;
  final bool isLast;

  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.theme,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: theme.colorScheme.secondary),
          title: Text(label, style: theme.textTheme.bodySmall),
          trailing: Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (!isLast)
          Padding(
            padding: AppSpacing.pageHorizontalPadding,
            child: Divider(height: 1, color: theme.colorScheme.outlineVariant),
          ),
      ],
    );
  }
}
