import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/widgets/empty_state.dart';
import 'package:ramro_postal_service/core/widgets/data_freshness_notice.dart';
import 'package:ramro_postal_service/core/widgets/error_state.dart';
import 'package:ramro_postal_service/core/widgets/header_section.dart';
import 'package:ramro_postal_service/core/widgets/loading_state.dart';
import 'package:ramro_postal_service/features/package/presentation/controllers/package_controller.dart';
import 'package:ramro_postal_service/features/subscription/data/models/subscribe_request.dart';

import '../../data/models/available_package.dart' show AvailablePackageModel;
import '../../../subscription/presentation/controllers/subscription_controller.dart';

class _CardTheme {
  final Color background;
  final Color priceColor;
  final Color ctaBackground;
  final Color ctaText;
  final Color ctaBorder;
  final Color checkColor;
  final Color tagBg;
  final Color tagText;
  final String? popularTag;

  const _CardTheme({
    required this.background,
    required this.priceColor,
    required this.ctaBackground,
    required this.ctaText,
    required this.ctaBorder,
    required this.checkColor,
    this.tagBg = Colors.transparent,
    this.tagText = Colors.transparent,
    this.popularTag,
  });
}

final _themes = [
  _CardTheme(
    background: AppBrandColors.light.white,
    priceColor: AppBrandColors.light.gray950,
    ctaBackground: AppBrandColors.light.gray950,
    ctaText: AppBrandColors.light.white,
    ctaBorder: AppBrandColors.light.gray950,
    checkColor: AppSemanticColors.light.success,
  ),
  _CardTheme(
    background: AppBrandColors.light.white,
    priceColor: AppBrandColors.light.gray950,
    ctaBackground: AppBrandColors.light.gray950,
    ctaText: AppBrandColors.light.white,
    ctaBorder: AppSemanticColors.light.success,
    checkColor: AppSemanticColors.light.success,
    tagBg: AppSemanticColors.light.successContainer,
    tagText: AppSemanticColors.light.onSuccessContainer,
    popularTag: 'Popular',
  ),
  _CardTheme(
    background: AppBrandColors.light.white,
    priceColor: AppBrandColors.light.gray950,
    ctaBackground: AppBrandColors.light.gray950,
    ctaText: AppBrandColors.light.white,
    ctaBorder: AppBrandColors.light.gray950,
    checkColor: AppSemanticColors.light.success,
  ),
];

class _PlanExtras {
  final String subtitle;
  final List<String> features;
  const _PlanExtras({required this.subtitle, required this.features});
}

_PlanExtras _extrasForIndex(int i, AvailablePackageModel pkg) {
  final price = pkg.price?.trim().isNotEmpty == true ? pkg.price : '0.00';
  final discountedPrice = pkg.discountPrice?.trim().isNotEmpty == true
      ? pkg.discountPrice
      : price;
  switch (i) {
    case 0:
      return _PlanExtras(
        subtitle: 'For new and growing businesses',
        features: [
          'One-time payment of NPR $price',
          'Instant account activation',
          '0% tax — fully transparent pricing',
          'Access to all basic features',
          'Email support (Mon–Fri)',
        ],
      );
    case 1:
      return _PlanExtras(
        subtitle: 'For scaling companies',
        features: [
          'NPR $discountedPrice one-time — best value',
          'Priority fraud protection',
          'Dedicated account manager',
          'Advanced analytics dashboard',
          '24/7 priority support',
        ],
      );
    default:
      return _PlanExtras(
        subtitle: 'For global and high-volume businesses',
        features: [
          'Custom pricing (contact sales)',
          'SLA 99.99% uptime guarantee',
          'Real-time risk scoring & analytics',
          'API customization & sandbox env',
          'Integration assistance & audit',
        ],
      );
  }
}

class AvailablePackageScreen extends StatefulWidget {
  const AvailablePackageScreen({super.key});

  @override
  State<AvailablePackageScreen> createState() => _AvailablePackageScreenState();
}

class _AvailablePackageScreenState extends State<AvailablePackageScreen> {
  late final PageController _pageCtrl = PageController(
    viewportFraction: 0.88,
    initialPage: 0,
  );
  int _currentPage = 0;
  final _packages = Get.find<PackageController>();
  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: context.brand.gray25,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAppBar(),

              HeaderSection(
                title: 'Choose your plan',
                subtitle: 'Swipe to compare — pick what fits best',
                padding: AppSpacing.only(
                  left: AppSpacing.xxl,
                  top: AppSpacing.xl,
                  right: AppSpacing.xxl,
                  bottom: AppSpacing.sm,
                ),
                titleStyle: theme.textTheme.titleLarge?.copyWith(
                  color: context.brand.gray950,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
                subtitleStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: context.brand.gray600,
                  fontWeight: FontWeight.w400,
                ),
              ),

              SizedBox(height: getVerticalSize(18)),

              Obx(() {
                final snapshot = _packages.packageSnapshot.value;
                if (snapshot?.isStale != true) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: AppSpacing.only(
                    left: AppSpacing.xxl,
                    right: AppSpacing.xxl,
                    bottom: AppSpacing.md,
                  ),
                  child: DataFreshnessNotice(
                    snapshot: snapshot,
                    onRetry: _packages.getPackages,
                  ),
                );
              }),

              Expanded(
                child: Obx(() {
                  final snapshot = _packages.packageSnapshot.value;
                  final error = _packages.packageError.value;
                  if (snapshot == null && error != null) {
                    return ErrorState(
                      title: 'Could not load packages',
                      message: error,
                      onRetry: _packages.getPackages,
                    );
                  }
                  if (snapshot == null) return const LoadingState();

                  final list = _packages.availablePackages;

                  if (list.isEmpty) {
                    return EmptyState(
                      title: 'No packages available right now.',
                      padding: AppSpacing.pageHorizontalPadding,
                    );
                  }

                  if (_currentPage >= list.length) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _currentPage = 0);
                      if (_pageCtrl.hasClients) {
                        _pageCtrl.jumpToPage(0);
                      }
                    });
                  }

                  return PageView.builder(
                    controller: _pageCtrl,
                    itemCount: list.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (_, i) {
                      final pkg = list[i];
                      final cardTheme = _themes[i % _themes.length];
                      final extras = _extrasForIndex(i, pkg);
                      final isActive = i == _currentPage;

                      return _PricingCard(
                        pkg: pkg,
                        cardTheme: cardTheme,
                        extras: extras,
                        isActive: isActive,
                        index: i,
                        isPackageCurrent:
                            !snapshot.isStale &&
                            _packages.packageError.value == null,
                      );
                    },
                  );
                }),
              ),

              AppSpacing.gapLg,

              Obx(() {
                if (_packages.isLoading.value) return const SizedBox.shrink();
                if (_packages.availablePackages.isEmpty) {
                  return SizedBox.shrink();
                }
                return _buildDots();
              }),

              const SizedBox(height: AppSpacing.jumbo),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: AppSpacing.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SmallIconBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          Text(
            'Packages',
            style: theme.textTheme.titleMedium?.copyWith(
              color: context.brand.gray950,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_packages.availablePackages.length, (i) {
        final active = i == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: getMargin(left: 3, right: 3),
          width: active ? getHorizontalSize(20) : getHorizontalSize(6),
          height: getVerticalSize(6),
          decoration: BoxDecoration(
            color: active ? context.brand.gray950 : context.brand.gray400,
            borderRadius: AppRadius.circular(AppRadius.xs),
          ),
        );
      }),
    );
  }
}

class _PricingCard extends StatelessWidget {
  final AvailablePackageModel pkg;
  final _CardTheme cardTheme;
  final _PlanExtras extras;
  final bool isActive;
  final int index;
  final bool isPackageCurrent;

  const _PricingCard({
    required this.pkg,
    required this.cardTheme,
    required this.extras,
    required this.isActive,
    required this.index,
    required this.isPackageCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final subscriptionController = Get.find<SubscriptionController>();
    final rawPrice = pkg.price?.trim();
    final price = rawPrice == null || rawPrice.isEmpty ? '0.00' : rawPrice;
    final packageTitle = pkg.title?.trim();
    final discountPrice = pkg.discountPrice?.trim();
    final hasDiscountPrice =
        discountPrice != null &&
        discountPrice.isNotEmpty &&
        discountPrice.toLowerCase() != 'null';

    return AnimatedScale(
      scale: isActive ? 1.0 : 0.94,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: isActive ? 1.0 : 0.60,
        duration: const Duration(milliseconds: 300),
        child: Padding(
          padding: getPadding(left: 10, right: 10, top: 2, bottom: 2),
          child: Container(
            decoration: BoxDecoration(
              color: cardTheme.background,
              borderRadius: BorderRadius.circular(getHorizontalSize(20)),
              border: Border.all(
                color: cardTheme.popularTag != null
                    ? context.semantic.successContainer
                    : context.brand.gray200,
                width: cardTheme.popularTag != null ? 1.5 : 1,
              ),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.shadow,
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                      BoxShadow(
                        color: Theme.of(
                          context,
                        ).colorScheme.shadow.withValues(alpha: .08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Padding(
              padding: AppSpacing.all(AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              packageTitle?.isNotEmpty == true
                                  ? packageTitle!
                                  : 'Package',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: context.brand.gray950,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            SizedBox(height: getVerticalSize(4)),
                            Text(
                              extras.subtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: context.brand.gray600,
                                fontWeight: FontWeight.w400,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (cardTheme.popularTag != null) ...[
                        SizedBox(width: getHorizontalSize(8)),
                        Container(
                          padding: getPadding(
                            left: 10,
                            right: 10,
                            top: 4,
                            bottom: 4,
                          ),
                          decoration: BoxDecoration(
                            color: cardTheme.tagBg,
                            borderRadius: BorderRadius.circular(
                              getHorizontalSize(100),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: getSize(6),
                                color: cardTheme.tagText,
                              ),
                              SizedBox(width: getHorizontalSize(4)),
                              Text(
                                cardTheme.popularTag!,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: cardTheme.tagText,
                                  fontSize: getFontSize(11),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                  SizedBox(height: getVerticalSize(22)),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Padding(
                        padding: getPadding(bottom: 5),
                        child: Text(
                          'NPR',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: cardTheme.priceColor,
                            fontSize: getFontSize(17),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      SizedBox(width: getHorizontalSize(8)),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.bottomLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            price,
                            maxLines: 1,
                            style: theme.textTheme.displayMedium?.copyWith(
                              color: cardTheme.priceColor,
                              fontSize: getFontSize(52),
                              fontWeight: FontWeight.w900,
                              letterSpacing: -2,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: getVerticalSize(6)),
                  Wrap(
                    spacing: getHorizontalSize(8),
                    runSpacing: getVerticalSize(2),
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hasDiscountPrice)
                        Text(
                          'NPR $discountPrice',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.brand.gray500,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: context.brand.gray500,
                          ),
                        ),
                      Text(
                        '/ ${pkg.packageType ?? 'one_time'}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: context.brand.gray600,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: getVerticalSize(22)),

                  SizedBox(
                    width: double.infinity,
                    child: Obx(() {
                      final packageId = pkg.id;
                      final subscription = subscriptionController
                          .mySubscription
                          .value
                          ?.subscription;
                      final subscribedPackageId =
                          subscription?.packageId ?? subscription?.package?.id;
                      final matchesCurrentPackage =
                          packageId != null && subscribedPackageId == packageId;
                      // Subscription status is the backend source of truth.
                      // Do not override an explicit `active` state using the
                      // local clock or a stale validUntil value.
                      final isActive =
                          subscription?.status?.trim().toLowerCase() ==
                          'active';
                      final canRenew = matchesCurrentPackage && !isActive;
                      final isSubscribed = subscription == null
                          ? pkg.hasSubscribed ?? false
                          : matchesCurrentPackage && isActive;
                      final isLoading =
                          packageId != null &&
                          (canRenew
                              ? subscriptionController.isRenewing(packageId)
                              : subscriptionController.isSubscribing(
                                  packageId,
                                ));
                      final subscriptionLookupComplete =
                          !subscriptionController.isGettingMySubscription.value;

                      return _RamroCtaButton(
                        cardTheme: cardTheme,
                        isSubscribed: isSubscribed,
                        isRenewal: canRenew,
                        isLoading: isLoading,
                        isEnabled:
                            isPackageCurrent && subscriptionLookupComplete,
                        onTap: () async {
                          if (packageId == null) {
                            Get.snackbar(
                              'Package unavailable',
                              'This package is missing its identifier.',
                            );
                            return;
                          }
                          final request = SubscribeRequest(
                            packageId: packageId,
                          );
                          final success = canRenew
                              ? await subscriptionController.renewSubscription(
                                  request,
                                )
                              : await subscriptionController.subscribePackage(
                                  request,
                                );
                          if (success) {
                            await Get.find<PackageController>().getPackages();
                          }
                        },
                      );
                    }),
                  ),

                  SizedBox(height: getVerticalSize(24)),

                  Divider(
                    height: AppSizes.dividerThickness,
                    color: context.brand.gray200,
                  ),
                  SizedBox(height: getVerticalSize(20)),

                  Expanded(
                    child: ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: extras.features.length,
                      separatorBuilder: (_, __) =>
                          SizedBox(height: getVerticalSize(12)),
                      itemBuilder: (_, i) => _FeatureRow(
                        text: extras.features[i],
                        checkColor: cardTheme.checkColor,
                      ),
                    ),
                  ),

                  SizedBox(height: getVerticalSize(16)),
                  _StatusRow(pkg: pkg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RamroCtaButton extends StatelessWidget {
  final _CardTheme cardTheme;
  final VoidCallback onTap;
  final bool isLoading;
  final bool isSubscribed;
  final bool isRenewal;
  final bool isEnabled;

  const _RamroCtaButton({
    required this.cardTheme,
    required this.onTap,
    required this.isLoading,
    required this.isSubscribed,
    required this.isRenewal,
    required this.isEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final label = isSubscribed
        ? 'Subscribed'
        : isRenewal
        ? 'Renew subscription'
        : 'Subscribe';

    return AppButton(
      label: label,
      loadingText: isRenewal ? 'Renewing...' : 'Subscribing...',
      isLoading: isLoading,
      isEnabled: isEnabled && !isSubscribed,
      onPressed: isEnabled && !isSubscribed ? onTap : null,
      height: getVerticalSize(48),
      borderRadius: AppRadius.lg,
      backgroundColor: cardTheme.ctaBackground,
      foregroundColor: context.brand.white,
      disabledBackgroundColor: cardTheme.ctaBackground,
      icon: isSubscribed
          ? Icon(
              Icons.verified_rounded,
              color: context.brand.white,
              size: AppSizes.iconSm,
            )
          : Icon(
              isRenewal ? Icons.refresh_rounded : Icons.arrow_forward_rounded,
              size: AppSizes.iconSm,
              color: context.brand.white,
            ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String text;
  final Color checkColor;
  const _FeatureRow({required this.text, required this.checkColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.check_rounded, color: checkColor, size: AppSizes.iconSm),
        AppSpacing.horizontalGapSm,
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.brand.gray900,
              fontWeight: FontWeight.w400,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  final AvailablePackageModel pkg;
  const _StatusRow({required this.pkg});

  @override
  Widget build(BuildContext context) {
    final isActive = pkg.status?.trim().toLowerCase() == 'active';
    return Row(
      children: [
        Container(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? context.semantic.successContainer
                : context.semantic.dangerContainer,
            borderRadius: AppRadius.chipRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpacing.xs,
                height: AppSpacing.xs,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive
                      ? context.semantic.success
                      : context.semantic.danger,
                ),
              ),
              AppSpacing.horizontalGapXs,
              Text(
                isActive ? 'Active' : 'Inactive',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isActive
                      ? context.semantic.onSuccessContainer
                      : context.semantic.onDangerContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        if (pkg.hasSubscribed ?? false) ...[
          AppSpacing.horizontalGapSm,
          Container(
            padding: AppSpacing.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.semantic.warningContainer,
              borderRadius: AppRadius.chipRadius,
              border: Border.all(color: context.semantic.warning),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.star_rounded,
                  size: AppSizes.iconXs,
                  color: context.semantic.warning,
                ),
                AppSpacing.horizontalGapXs,
                Text(
                  'Subscribed',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: context.semantic.onWarningContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
        const Spacer(),
        Text(
          '${double.parse(pkg.tax ?? '0').toStringAsFixed(0)}% tax',
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.brand.gray500,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _SmallIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _SmallIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadius.circular(AppRadius.lg),
      onTap: onTap,
      child: Container(
        width: AppSizes.avatarMd,
        height: AppSizes.avatarMd,
        decoration: BoxDecoration(
          color: context.brand.white,
          borderRadius: AppRadius.circular(AppRadius.lg),
          border: Border.all(color: context.brand.gray200),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow,
              blurRadius: AppSpacing.sm,
              offset: const Offset(0, AppSpacing.xxs),
            ),
          ],
        ),
        child: Icon(icon, color: context.brand.gray950, size: AppSizes.iconSm),
      ),
    );
  }
}
