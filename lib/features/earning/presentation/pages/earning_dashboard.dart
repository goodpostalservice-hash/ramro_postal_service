import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/features/earning/presentation/controllers/earning_controller.dart';

import '../../../../core/widgets/custom_app_widget.dart';
import '../../../../core/widgets/data_freshness_notice.dart';

class EarningDashboardView extends StatefulWidget {
  const EarningDashboardView({super.key});

  @override
  State<EarningDashboardView> createState() => _EarningDashboardViewState();
}

class _EarningDashboardViewState extends State<EarningDashboardView> {
  late final EarningController controller;
  int _selectedPeriodIndex = 0;

  @override
  void initState() {
    super.initState();
    controller = Get.find<EarningController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appTheme.gray25,
      appBar: backAppBar('Earnings', context),
      body: Obx(() {
        if (controller.isLoading.value && !controller.hasEarningsData) {
          return const Center(child: CircularProgressIndicator());
        }

        final error = controller.errorMessage.value;
        if (error?.trim().isNotEmpty == true && !controller.hasEarningsData) {
          return _EarningsError(
            message: error!,
            onRetry: controller.loadEarnings,
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadEarnings,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.jumbo,
            ),
            children: [
              _EarningsTabs(
                segments: const ['Today', 'All time'],
                selectedIndex: _selectedPeriodIndex,
                onChanged: (index) {
                  if (_selectedPeriodIndex == index) return;
                  setState(() => _selectedPeriodIndex = index);
                },
              ),
              AppSpacing.gapMd,
              if (_selectedPeriodIndex == 0 &&
                  controller.todayEarningSnapshot.value?.isStale == true) ...[
                DataFreshnessNotice(
                  snapshot: controller.todayEarningSnapshot.value,
                  onRetry: controller.loadEarnings,
                ),
                AppSpacing.gapMd,
              ],
              if (_selectedPeriodIndex == 1 &&
                  controller.totalEarningSnapshot.value?.isStale == true) ...[
                DataFreshnessNotice(
                  snapshot: controller.totalEarningSnapshot.value,
                  onRetry: controller.loadEarnings,
                ),
                AppSpacing.gapMd,
              ],
              if ((_selectedPeriodIndex == 0
                      ? controller.todayEarningSnapshot.value
                      : controller.totalEarningSnapshot.value) ==
                  null)
                _PeriodUnavailable(
                  message: _selectedPeriodIndex == 0
                      ? controller.todayError.value
                      : controller.totalError.value,
                  onRetry: controller.loadEarnings,
                )
              else
                _EarningsHero(
                  isToday: _selectedPeriodIndex == 0,
                  amount: _selectedPeriodIndex == 0
                      ? controller.todayEarnings
                      : controller.totalEarnings,
                ),
              if (controller.todayEarningSnapshot.value != null &&
                  controller.totalEarningSnapshot.value != null) ...[
                AppSpacing.gapLg,
                _TodayInsight(
                  today: controller.todayEarnings,
                  total: controller.totalEarnings,
                ),
                if (controller.todayEarnings == 0 &&
                    controller.totalEarnings == 0) ...[
                  AppSpacing.gapLg,
                  const _EmptyEarnings(),
                ],
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _PeriodUnavailable extends StatelessWidget {
  const _PeriodUnavailable({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardInsets,
      decoration: BoxDecoration(
        color: context.semantic.warningContainer,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            color: context.semantic.onWarningContainer,
          ),
          AppSpacing.horizontalGapMd,
          Expanded(
            child: Text(
              message ?? 'This earning period is currently unavailable.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.semantic.onWarningContainer,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Retry',
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            color: context.semantic.onWarningContainer,
          ),
        ],
      ),
    );
  }
}

class _EarningsTabs extends StatelessWidget {
  const _EarningsTabs({
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
  });

  static const _background = Color(0x1F787880);
  static const _radius = 9.0;
  static const _padding = 2.0;
  static const _height = 41.0;

  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height,
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / segments.length;

          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: selectedIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(_radius - 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(segments.length, (index) {
                  return Expanded(
                    child: InkWell(
                      onTap: () => onChanged(index),
                      borderRadius: BorderRadius.circular(_radius - 1),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          style: Theme.of(context).textTheme.labelLarge!
                              .copyWith(
                                color: selectedIndex == index
                                    ? appTheme.black
                                    : appTheme.gray600,
                              ),
                          child: Text(segments[index]),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EarningsHero extends StatelessWidget {
  const _EarningsHero({required this.isToday, required this.amount});

  final bool isToday;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFA73D), Color(0xFFFF910D), Color(0xFFD67500)],
        ),
        borderRadius: AppRadius.circular(AppRadius.xxl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33FF910D),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -12,
            top: -14,
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: 112,
              color: Color(0x24FFFFFF),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: const BoxDecoration(
                      color: Color(0x29FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.payments_rounded,
                      color: Colors.white,
                      size: AppSizes.iconMd,
                    ),
                  ),
                  AppSpacing.horizontalGapSm,
                  Text(
                    isToday ? "Today's earnings" : 'Total earnings',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
              AppSpacing.gapLg,
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  '\$${amount.toStringAsFixed(2)}',
                  key: ValueKey('$isToday-$amount'),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
              ),
              AppSpacing.gapSm,
              Text(
                isToday
                    ? 'Your earnings since midnight'
                    : 'Everything you have earned with Ramro',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayInsight extends StatelessWidget {
  const _TodayInsight({required this.today, required this.total});

  final double today;
  final double total;

  @override
  Widget build(BuildContext context) {
    final share = total <= 0 ? 0.0 : (today / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: appTheme.white,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: appTheme.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights_rounded,
                color: appTheme.orangeBase,
                size: AppSizes.iconLg,
              ),
              AppSpacing.horizontalGapSm,
              Expanded(
                child: Text(
                  'Today at a glance',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                '${(share * 100).toStringAsFixed(0)}%',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: appTheme.orange100),
              ),
            ],
          ),
          AppSpacing.gapMd,
          ClipRRect(
            borderRadius: AppRadius.chipRadius,
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              backgroundColor: appTheme.gray100,
              valueColor: AlwaysStoppedAnimation(appTheme.orangeBase),
            ),
          ),
          AppSpacing.gapSm,
          Text(
            total <= 0
                ? 'Complete deliveries to start building your earnings.'
                : 'Today contributes ${(share * 100).toStringAsFixed(0)}% of your lifetime earnings.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _EmptyEarnings extends StatelessWidget {
  const _EmptyEarnings();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: appTheme.gray100,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Column(
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: AppSizes.iconXxl,
            color: appTheme.gray600,
          ),
          AppSpacing.gapMd,
          Text(
            'No earnings yet',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          AppSpacing.gapXs,
          Text(
            'Your completed-delivery earnings will appear here.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _EarningsError extends StatelessWidget {
  const _EarningsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: AppSizes.iconXxl,
              color: appTheme.gray600,
            ),
            AppSpacing.gapMd,
            Text(
              'Could not load earnings',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            AppSpacing.gapSm,
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            AppSpacing.gapLg,
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
