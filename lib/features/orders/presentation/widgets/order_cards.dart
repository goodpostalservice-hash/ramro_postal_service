import 'package:flutter/material.dart';

import '../../../../core/constants/size_utils.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/design_system/styles/custom_text_styles.dart';
import '../../data/models/order_history_response.dart';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.isDriver = true,
  });

  final Orders order;
  final VoidCallback onTap;
  final bool isDriver;

  String _text(String? value, String fallback) {
    final result = value?.trim() ?? '';
    return result.isEmpty ? fallback : result;
  }

  String _date(String? value) {
    if (value == null || value.trim().isEmpty) return 'Date unavailable';
    final parsed = DateTime.tryParse(value)?.toLocal();
    if (parsed == null) return value;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = parsed.hour == 0
        ? 12
        : (parsed.hour > 12 ? parsed.hour - 12 : parsed.hour);
    final minute = parsed.minute.toString().padLeft(2, '0');
    final period = parsed.hour >= 12 ? 'PM' : 'AM';
    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year} · $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final semantic = context.semantic;
    final status = _text(order.status, 'pending').toLowerCase();
    final statusStyle = _statusStyle(status, semantic);

    return Material(
      color: brand.white,
      borderRadius: AppRadius.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isDriver ? onTap : null,
        child: Container(
          padding: AppSpacing.cardInsets,
          decoration: BoxDecoration(
            border: Border.all(color: brand.gray200),
            borderRadius: AppRadius.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isDriver) ...[
                _CustomerOrderHeader(
                  order: order,
                  status: status,
                  statusStyle: statusStyle,
                  createdAt: _date(order.createdAt),
                ),
                AppSpacing.gapXl,
                _CustomerDeliverySummary(order: order),
                AppSpacing.gapLg,
                Divider(
                  color: brand.gray200,
                  height: AppSizes.dividerThickness,
                ),
                AppSpacing.gapMd,
                _CustomerOrderFooter(order: order),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _date(order.createdAt),
                        style: CustomTextStyles.bodyMediumGray14_400.copyWith(
                          color: brand.gray700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: AppSpacing.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: statusStyle.background,
                        borderRadius: AppRadius.chipRadius,
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: CustomTextStyles.bodySmallGray800_12_400
                            .copyWith(
                              color: statusStyle.foreground,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapXl,
                _RoutePoint(
                  label: 'PICKUP',
                  address: _text(
                    order.pickupLocation,
                    'Pickup location unavailable',
                  ),
                  color: semantic.success,
                  connectorColor: brand.gray200,
                ),
                _RoutePoint(
                  label: 'DESTINATION',
                  address: _text(
                    order.deliveryLocation ?? order.shippingAddress,
                    'Destination unavailable',
                  ),
                  color: semantic.danger,
                  connectorColor: brand.gray200,
                  isLast: true,
                ),
                AppSpacing.gapLg,
                Divider(
                  color: brand.gray200,
                  height: AppSizes.dividerThickness,
                ),
                AppSpacing.gapMd,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total amount',
                        style: CustomTextStyles.bodySmallGray800_12_400
                            .copyWith(color: brand.gray600),
                      ),
                    ),
                    Text(
                      'Rs. ${_text(order.totalAmount, '0.00')}',
                      style: CustomTextStyles.titleSmallBlack.copyWith(
                        color: brand.gray950,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    AppSpacing.horizontalGapSm,
                    Icon(Icons.chevron_right_rounded, color: brand.gray500),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  ({Color background, Color foreground}) _statusStyle(
    String status,
    AppSemanticColors colors,
  ) {
    if (status == 'completed' || status == 'delivered') {
      return (
        background: colors.successContainer,
        foreground: colors.onSuccessContainer,
      );
    }
    if (status == 'cancelled' || status == 'canceled') {
      return (
        background: colors.dangerContainer,
        foreground: colors.onDangerContainer,
      );
    }
    if (status == 'accepted' || status == 'picked_up') {
      return (
        background: colors.infoContainer,
        foreground: colors.onInfoContainer,
      );
    }
    return (
      background: colors.warningContainer,
      foreground: colors.onWarningContainer,
    );
  }
}

class _CustomerOrderHeader extends StatelessWidget {
  const _CustomerOrderHeader({
    required this.order,
    required this.status,
    required this.statusStyle,
    required this.createdAt,
  });

  final Orders order;
  final String status;
  final ({Color background, Color foreground}) statusStyle;
  final String createdAt;

  @override
  Widget build(BuildContext context) {
    final tracking = order.trackingNumber?.trim();
    final reference = tracking?.isNotEmpty == true
        ? tracking!
        : '#${order.id ?? order.orderUuid ?? '—'}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSpacing.colossal,
          height: AppSpacing.colossal,
          decoration: BoxDecoration(
            color: context.brand.gray100,
            borderRadius: AppRadius.circular(AppRadius.lg),
          ),
          child: Icon(Icons.inventory_2_outlined, color: context.brand.gray800),
        ),
        AppSpacing.horizontalGapMd,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                createdAt,
                style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
                  color: context.brand.gray500,
                ),
              ),
              AppSpacing.gapXs,
              Text(
                order.orderCategory?.trim().isNotEmpty == true
                    ? order.orderCategory!.trim()
                    : 'Delivery order',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CustomTextStyles.titleSmallBlack.copyWith(
                  color: context.brand.gray950,
                  fontWeight: FontWeight.w600,
                ),
              ),
              AppSpacing.gapXs,
              Text(
                'Tracking $reference',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
                  color: context.brand.gray600,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.horizontalGapSm,
        Container(
          padding: AppSpacing.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: statusStyle.background,
            borderRadius: AppRadius.chipRadius,
          ),
          child: Text(
            status.replaceAll('_', ' ').toUpperCase(),
            style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
              color: statusStyle.foreground,
              fontWeight: FontWeight.w600,
              fontSize: getFontSize(10),
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomerDeliverySummary extends StatelessWidget {
  const _CustomerDeliverySummary({required this.order});
  final Orders order;

  @override
  Widget build(BuildContext context) {
    final destination = order.deliveryLocation?.trim().isNotEmpty == true
        ? order.deliveryLocation!.trim()
        : order.shippingAddress?.trim().isNotEmpty == true
        ? order.shippingAddress!.trim()
        : order.receiverCoordinates?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          order.receiverName?.trim().isNotEmpty == true
              ? 'Deliver to ${order.receiverName!.trim()}'
              : 'Delivery destination',
          style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
            color: context.brand.gray600,
          ),
        ),
        AppSpacing.gapXs,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: AppSizes.iconSm,
              color: context.semantic.danger,
            ),
            AppSpacing.horizontalGapSm,
            Expanded(
              child: Text(
                destination?.isNotEmpty == true
                    ? destination!
                    : 'Destination unavailable',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: CustomTextStyles.bodyMediumBlack_14_500.copyWith(
                  color: context.brand.gray900,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CustomerOrderFooter extends StatelessWidget {
  const _CustomerOrderFooter({required this.order});
  final Orders order;

  @override
  Widget build(BuildContext context) {
    final payment = order.paymentStatus?.trim();
    return Row(
      children: [
        if (payment?.isNotEmpty == true) ...[
          Icon(
            Icons.payments_outlined,
            size: AppSizes.iconSm,
            color: context.brand.gray600,
          ),
          AppSpacing.horizontalGapXs,
          Text(
            '${payment![0].toUpperCase()}${payment.substring(1)} payment',
            style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
              color: context.brand.gray600,
            ),
          ),
          AppSpacing.horizontalGapMd,
        ],
        Expanded(
          child: Text(
            'Rs. ${order.totalAmount?.trim().isNotEmpty == true ? order.totalAmount!.trim() : '0.00'}',
            textAlign: TextAlign.right,
            style: CustomTextStyles.titleSmallBlack.copyWith(
              color: context.brand.gray950,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoutePoint extends StatelessWidget {
  const _RoutePoint({
    required this.label,
    required this.address,
    required this.color,
    required this.connectorColor,
    this.isLast = false,
  });

  final String label;
  final String address;
  final Color color;
  final Color connectorColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: AppSizes.iconMd,
          child: Column(
            children: [
              Container(
                width: AppSpacing.md,
                height: AppSpacing.md,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: AppSizes.dividerThickness,
                    margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    color: connectorColor,
                  ),
                ),
            ],
          ),
        ),
        AppSpacing.horizontalGapMd,
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: CustomTextStyles.bodySmallGray800_12_400.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                AppSpacing.gapXs,
                Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CustomTextStyles.bodyMediumBlack_14_500.copyWith(
                    color: context.brand.gray900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
