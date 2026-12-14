import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/widgets/custom_app_widget.dart';
import 'package:ramro_postal_service/core/widgets/custom_button.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/core/design_system/design_system.dart';
import 'package:ramro_postal_service/core/services/location_service.dart';

import '../../../../core/models/data_snapshot.dart';
import '../../../../core/widgets/data_freshness_notice.dart';
import '../../data/models/order.dart';
import '../../data/models/order_details_response.dart';
import '../../data/models/update_order_request.dart';
import '../../../home/presentation/controllers/naviagtion_controller.dart';
import '../controllers/orders_controller.dart';

class OrderDetailView extends StatefulWidget {
  const OrderDetailView({super.key, required this.orderId});

  final int? orderId;

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  late final OrdersController controller;
  bool isStartingNavigation = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OrdersController>();
    if (widget.orderId != null) {
      controller.getOrderDetails(widget.orderId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      appBar: backAppBar('Order Details', context),
      body: widget.orderId == null
          ? const _DetailMessage(
              icon: Icons.link_off_rounded,
              title: 'Invalid order',
              message: 'No valid order ID was supplied.',
            )
          : Obx(() {
              final order = controller.orderDetailsResult.value.order;
              final error = controller.orderDetailsError.value;
              final snapshot = controller.orderDetailsSnapshot.value;

              if (controller.isLoading.value && order == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (error != null && order == null) {
                return _DetailMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load order',
                  message: error,
                  onRetry: () => controller.getOrderDetails(widget.orderId!),
                );
              }
              if (order == null) {
                return _DetailMessage(
                  icon: Icons.inventory_2_outlined,
                  title: 'Order not found',
                  message: 'The order details response was empty.',
                  onRetry: () => controller.getOrderDetails(widget.orderId!),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.getOrderDetails(widget.orderId!),
                child: _DetailContent(
                  order: order,
                  snapshot: snapshot,
                  isReadOnly: !controller.hasCurrentOrderDetails,
                  isUpdatingStatus: controller.isUpdatingStatus.value,
                  isStartingNavigation: isStartingNavigation,
                  onRetry: () => controller.getOrderDetails(widget.orderId!),
                  onNavigate: () => _startNavigation(order),
                  onStatusSelected: (status) => _confirmAndUpdateStatus(status),
                ),
              );
            }),
    );
  }

  Future<void> _confirmAndUpdateStatus(String status) async {
    if (!controller.hasCurrentOrderDetails) {
      _showRefreshRequired();
      return;
    }

    final isDestructive = status == 'cancelled';
    final isPickup = status == 'picked_up';
    final needsConfirmation =
        isDestructive || isPickup || status == 'completed';
    if (needsConfirmation) {
      final semanticColors = context.semantic;
      final brandColors = context.brand;
      final textTheme = Theme.of(context).textTheme;
      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          icon: Icon(
            isDestructive
                ? Icons.warning_amber_rounded
                : isPickup
                ? Icons.inventory_2_outlined
                : Icons.task_alt_rounded,
            color: isDestructive
                ? semanticColors.danger
                : semanticColors.success,
          ),
          title: Text(
            isDestructive
                ? 'Cancel this order?'
                : isPickup
                ? 'Confirm parcel pickup?'
                : 'Complete this order?',
            style: textTheme.titleMedium?.copyWith(color: brandColors.gray950),
          ),
          content: Text(
            isDestructive
                ? 'This will mark the delivery as cancelled.'
                : isPickup
                ? 'Confirm that you have collected the parcel. Navigation will then switch to the delivery destination.'
                : 'Confirm that the delivery has been completed successfully.',
            style: textTheme.bodyMedium?.copyWith(color: brandColors.gray600),
          ),
          actionsPadding: AppSpacing.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.lg,
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Go back',
                    variant: AppButtonVariant.outlined,
                    height: AppSizes.buttonHeightSm,
                    onPressed: () => Get.back(result: false),
                    foregroundColor: brandColors.gray600,
                    borderRadius: AppRadius.lg,
                    padding: AppSpacing.buttonPadding,
                  ),
                ),
                AppSpacing.horizontalGapMd,
                Expanded(
                  child: AppButton(
                    label: isDestructive
                        ? 'Cancel order'
                        : isPickup
                        ? 'Confirm'
                        : 'Complete order',
                    height: AppSizes.buttonHeightSm,
                    onPressed: () => Get.back(result: true),
                    backgroundColor: isDestructive
                        ? semanticColors.danger
                        : semanticColors.success,
                    foregroundColor: isDestructive
                        ? semanticColors.onDanger
                        : semanticColors.onSuccess,
                    borderRadius: AppRadius.lg,
                    padding: AppSpacing.buttonPadding,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await controller.updateOrderStatus(
      UpdateOrderRequest(orderId: widget.orderId!, status: status),
    );
  }

  Future<void> _startNavigation(Order order) async {
    if (!controller.hasCurrentOrderDetails) {
      _showRefreshRequired();
      return;
    }

    final status = order.status?.trim().toLowerCase();
    final navigateToPickup = status == 'accepted';
    final navigateToDestination = status == 'picked_up';
    if (!navigateToPickup && !navigateToDestination) {
      Get.snackbar(
        'Navigation unavailable',
        'Update the order status before starting navigation.',
      );
      return;
    }

    final targetLat = double.tryParse(
      navigateToPickup
          ? order.senderLatitude ?? ''
          : order.receiverLatitude ?? '',
    );
    final targetLng = double.tryParse(
      navigateToPickup
          ? order.senderLongitude ?? ''
          : order.receiverLongitude ?? '',
    );
    if (targetLat == null ||
        targetLng == null ||
        targetLat < -90 ||
        targetLat > 90 ||
        targetLng < -180 ||
        targetLng > 180) {
      Get.snackbar(
        navigateToPickup ? 'Pickup unavailable' : 'Destination unavailable',
        'This order does not contain valid ${navigateToPickup ? 'pickup' : 'destination'} coordinates.',
      );
      return;
    }

    setState(() => isStartingNavigation = true);
    try {
      final origin = await LocationService.requestLocationForNavigation();
      if (origin == null) {
        Get.snackbar(
          'Location unavailable',
          'Enable location services and grant permission to navigate.',
        );
        return;
      }

      final navigationController =
          Get.isRegistered<MapboxNavigationController>()
          ? Get.find<MapboxNavigationController>()
          : Get.put(MapboxNavigationController());

      final navigationSession = navigationController.startNavigation(
        originLat: origin.latitude,
        originLng: origin.longitude,
        destinationLat: targetLat,
        destinationLng: targetLng,
        originName: 'Current location',
        destinationName: navigateToPickup
            ? order.pickupLocation?.trim().isNotEmpty == true
                  ? order.pickupLocation!
                  : 'Pickup location'
            : order.deliveryLocation?.trim().isNotEmpty == true
            ? order.deliveryLocation!
            : 'Delivery destination',
        simulateRoute: false,
      );

      // Mapbox keeps this Future open for the complete navigation session.
      // The button loading state should represent launch only, not the trip.
      if (mounted) setState(() => isStartingNavigation = false);
      await navigationSession;
    } catch (error) {
      Get.snackbar('Navigation unavailable', error.toString());
    } finally {
      if (mounted) setState(() => isStartingNavigation = false);
    }
  }

  void _showRefreshRequired() {
    Get.snackbar(
      'Refresh required',
      'Refresh this order to enable navigation and delivery actions.',
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({
    required this.order,
    required this.snapshot,
    required this.isReadOnly,
    required this.isUpdatingStatus,
    required this.isStartingNavigation,
    required this.onRetry,
    required this.onNavigate,
    required this.onStatusSelected,
  });

  final Order order;
  final DataSnapshot<OrderDetailsResponse>? snapshot;
  final bool isReadOnly;
  final bool isUpdatingStatus;
  final bool isStartingNavigation;
  final VoidCallback onRetry;
  final VoidCallback onNavigate;
  final ValueChanged<String> onStatusSelected;
  static const green = Color(0xFF28A65A);
  static const ink = Color(0xFF171A1F);

  String value(String? input, [String fallback = 'Not available']) {
    final text = input?.trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        if (snapshot?.isStale == true) ...[
          DataFreshnessNotice(snapshot: snapshot, onRetry: onRetry),
          AppSpacing.gapSm,
        ],
        if (isReadOnly) ...[const _ReadOnlyOrderNotice(), AppSpacing.gapMd],
        _HeroCard(order: order),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Delivery route',
          icon: Icons.route_rounded,
          child: Column(
            children: [
              _RouteRow(
                label: 'PICKUP',
                address: value(order.pickupLocation),
                color: green,
                isLast: false,
              ),
              _RouteRow(
                label: 'DESTINATION',
                address: value(
                  order.deliveryLocation,
                  value(order.shippingAddress),
                ),
                color: const Color(0xFFE84C4F),
                isLast: true,
              ),
              if (_canNavigate(order)) ...[
                AppSpacing.gapLg,
                Divider(
                  color: context.brand.gray200,
                  height: AppSizes.dividerThickness,
                ),
                AppSpacing.gapLg,
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: _navigationLabel(order),
                    loadingText: 'Starting navigation...',
                    isLoading: isStartingNavigation,
                    isEnabled: !isReadOnly && !isStartingNavigation,
                    height: AppSizes.buttonHeightSm,
                    borderRadius: AppRadius.lg,
                    onPressed: isReadOnly ? null : onNavigate,
                    icon: Icon(
                      Icons.navigation_rounded,
                      size: AppSizes.iconSm,
                      color: isReadOnly
                          ? context.brand.gray400
                          : context.brand.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Receiver',
          icon: Icons.person_outline_rounded,
          child: Row(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: Color(0xFFEAF7EF),
                child: Icon(Icons.person_rounded, color: green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value(order.receiverName),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value(order.receiverPhone),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF717680),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Payment summary',
          icon: Icons.receipt_long_outlined,
          child: Column(
            children: [
              _MoneyRow(label: 'Delivery fee', amount: order.deliveryFee),
              _MoneyRow(label: 'Tax', amount: order.taxAmount),
              _MoneyRow(
                label: 'Discount',
                amount: order.discountAmount,
                negative: true,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1),
              ),
              _MoneyRow(
                label: 'Total amount',
                amount: order.totalAmount,
                total: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          title: 'Order information',
          icon: Icons.info_outline_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                Icons.two_wheeler_rounded,
                value(order.vechicleType, 'Vehicle'),
              ),
              _InfoPill(
                Icons.speed_rounded,
                value(order.orderPriority, 'Normal'),
              ),
              _InfoPill(
                Icons.payments_outlined,
                value(order.paymentMethod, 'Payment N/A'),
              ),
              _InfoPill(
                Icons.inventory_2_outlined,
                value(order.deliveryScope, 'Standard'),
              ),
            ],
          ),
        ),
        if (SStorageUtil.getUserRole() == 'driver') ...[
          const SizedBox(height: 14),
          _OrderStatusActions(
            currentStatus: value(order.status, 'pending').toLowerCase(),
            isReadOnly: isReadOnly,
            isUpdating: isUpdatingStatus,
            onSelected: onStatusSelected,
          ),
        ],
      ],
    );
  }

  bool _canNavigate(Order order) {
    if (SStorageUtil.getUserRole() != 'driver') return false;
    final status = order.status?.trim().toLowerCase();
    return status == 'accepted' || status == 'picked_up';
  }

  String _navigationLabel(Order order) {
    return order.status?.trim().toLowerCase() == 'accepted'
        ? 'Navigate to pickup'
        : 'Navigate to destination';
  }
}

class _OrderStatusActions extends StatelessWidget {
  const _OrderStatusActions({
    required this.currentStatus,
    required this.isReadOnly,
    required this.isUpdating,
    required this.onSelected,
  });

  final String currentStatus;
  final bool isReadOnly;
  final bool isUpdating;
  final ValueChanged<String> onSelected;

  String get normalizedStatus =>
      currentStatus == 'canceled' ? 'cancelled' : currentStatus;

  @override
  Widget build(BuildContext context) {
    final status = normalizedStatus;
    final isTerminal =
        status == 'completed' || status == 'delivered' || status == 'cancelled';
    final isAccepted = status == 'accepted';
    final isPickedUp = status == 'picked_up';

    return _SectionCard(
      title: 'Delivery status',
      icon: Icons.sync_alt_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _StatusStep(
                label: 'Accepted',
                icon: Icons.inventory_2_outlined,
                active: isAccepted,
                complete: isPickedUp || status == 'completed',
              ),
              const _StatusConnector(),
              _StatusStep(
                label: 'Picked up',
                icon: Icons.local_shipping_outlined,
                active: isPickedUp,
                complete: status == 'completed',
              ),
              const _StatusConnector(),
              _StatusStep(
                label: 'Completed',
                icon: Icons.task_alt_rounded,
                active: status == 'completed',
                complete: false,
              ),
            ],
          ),
          if (status == 'cancelled') ...[
            AppSpacing.gapLg,
            Container(
              padding: AppSpacing.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: context.semantic.dangerContainer,
                borderRadius: AppRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    color: context.semantic.danger,
                    size: AppSizes.iconMd,
                  ),
                  AppSpacing.horizontalGapSm,
                  Text(
                    'This order was cancelled',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.semantic.onDangerContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!isTerminal) ...[
            AppSpacing.gapXl,
            AppButton(
              label: isAccepted
                  ? 'Confirm pickup'
                  : isPickedUp
                  ? 'Mark as completed'
                  : 'Accept order',
              loadingText: 'Updating status...',
              isLoading: isUpdating,
              isEnabled: !isReadOnly && !isUpdating,
              onPressed: isReadOnly
                  ? null
                  : () => onSelected(
                      isAccepted
                          ? 'picked_up'
                          : isPickedUp
                          ? 'completed'
                          : 'accepted',
                    ),
              height: AppSizes.buttonHeightSm,
              borderRadius: AppRadius.lg,
              backgroundColor: context.semantic.success,
              foregroundColor: isReadOnly
                  ? context.brand.gray500
                  : context.semantic.onSuccess,
              disabledBackgroundColor: isReadOnly
                  ? context.brand.gray200
                  : context.semantic.success,
              icon: Icon(
                isAccepted
                    ? Icons.inventory_2_outlined
                    : isPickedUp
                    ? Icons.task_alt_rounded
                    : Icons.check_circle_outline_rounded,
                size: AppSizes.iconSm,
                color: isReadOnly
                    ? context.brand.gray500
                    : context.semantic.onSuccess,
              ),
            ),
            if (!isPickedUp) ...[
              AppSpacing.gapSm,
              AppButton(
                label: 'Cancel order',
                variant: AppButtonVariant.outlined,
                onPressed: isReadOnly || isUpdating
                    ? null
                    : () => onSelected('cancelled'),
                isEnabled: !isReadOnly && !isUpdating,
                height: AppSizes.buttonHeightSm,
                borderRadius: AppRadius.lg,
                foregroundColor: context.semantic.danger,
                icon: Icon(
                  Icons.cancel_outlined,
                  size: AppSizes.iconSm,
                  color: context.semantic.danger,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _StatusStep extends StatelessWidget {
  const _StatusStep({
    required this.label,
    required this.icon,
    required this.active,
    required this.complete,
  });

  final String label;
  final IconData icon;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semantic;
    final brandColors = context.brand;
    final highlighted = active || complete;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: highlighted
                ? semanticColors.successContainer
                : brandColors.gray100,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? semanticColors.success : Colors.transparent,
              width: AppSizes.dividerThickness * 2,
            ),
          ),
          child: Icon(
            complete ? Icons.check_rounded : icon,
            size: AppSizes.iconSm,
            color: highlighted ? semanticColors.success : brandColors.gray500,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: highlighted ? brandColors.gray900 : brandColors.gray500,
          ),
        ),
      ],
    );
  }
}

class _StatusConnector extends StatelessWidget {
  const _StatusConnector();

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(
        bottom: AppSpacing.xl,
        left: AppSpacing.xs,
        right: AppSpacing.xs,
      ),
      child: Divider(
        color: context.brand.gray200,
        thickness: AppSizes.dividerThickness,
      ),
    ),
  );
}

class _ReadOnlyOrderNotice extends StatelessWidget {
  const _ReadOnlyOrderNotice();

  @override
  Widget build(BuildContext context) => Container(
    padding: AppSpacing.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: context.brand.gray100,
      borderRadius: AppRadius.circular(AppRadius.lg),
      border: Border.all(color: context.brand.gray200),
    ),
    child: Row(
      children: [
        Icon(
          Icons.lock_clock_outlined,
          size: AppSizes.iconSm,
          color: context.brand.gray700,
        ),
        AppSpacing.horizontalGapSm,
        Expanded(
          child: Text(
            'Read-only until the latest order details are loaded.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.brand.gray700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final status = (order.status?.trim().isNotEmpty ?? false)
        ? order.status!
        : 'Pending';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF171A1F), Color(0xFF293039)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ORDER',
                      style: TextStyle(
                        color: Color(0xFFADB3BC),
                        fontSize: 11,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${order.orderUuid ?? order.id ?? '—'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF72DC9B),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'TOTAL AMOUNT',
            style: TextStyle(
              color: Color(0xFFADB3BC),
              fontSize: 11,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Rs. ${order.totalAmount ?? '0.00'}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFEAECF0)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A101828),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: _DetailContent.ink),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _DetailContent.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.label,
    required this.address,
    required this.color,
    required this.isLast,
  });
  final String label;
  final String address;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 20,
          child: Column(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withValues(alpha: .18),
                    width: 3,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.5,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: const Color(0xFFD8DCE2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address,
                  style: const TextStyle(
                    color: _DetailContent.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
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

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    this.amount,
    this.negative = false,
    this.total = false,
  });
  final String label;
  final String? amount;
  final bool negative;
  final bool total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: total ? _DetailContent.ink : const Color(0xFF717680),
              fontSize: total ? 15 : 13,
              fontWeight: total ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          '${negative ? '- ' : ''}Rs. ${amount ?? '0.00'}',
          style: TextStyle(
            color: total ? _DetailContent.green : _DetailContent.ink,
            fontSize: total ? 17 : 13,
            fontWeight: total ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _InfoPill extends StatelessWidget {
  const _InfoPill(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xFFF6F7F9),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF626A75)),
        const SizedBox(width: 6),
        Text(
          text.replaceAll('_', ' '),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF4C535D),
          ),
        ),
      ],
    ),
  );
}

class _DetailMessage extends StatelessWidget {
  const _DetailMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: const Color(0xFF98A0AA)),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF717680), height: 1.4),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
