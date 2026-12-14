import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/widgets/custom_app_widget.dart';
import 'package:ramro_postal_service/core/widgets/empty_state.dart';
import 'package:ramro_postal_service/core/widgets/info_card.dart';

import '../../data/models/available_order_response.dart';
import '../controllers/available_order_controller.dart';

class AvailableOrdersScreen extends GetView<AvailableOrderController> {
  const AvailableOrdersScreen({super.key});

  static const Color _success = Color(0xFF34C759);
  static const Color _danger = Color(0xFFFF3B30);
  static const Color _warning = Color(0xFFFF9500);
  static const Color _info = Color(0xFF007AFF);

  @override
  Widget build(BuildContext context) {
    // ensures your saved responsive system is initialized if your project uses it
    // ignore: unused_local_variable
    final mediaQueryData = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: appTheme.gray25,
      appBar: backAppBar("Available Orders", context),
      body: SafeArea(
        child: Obx(() {
          final orders = controller.orders;
          final error = controller.errorMessage.value;

          if (controller.isLoading.value && orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (error?.trim().isNotEmpty == true && orders.isEmpty) {
            return _OrdersMessageList(
              onRefresh: controller.getAvailableOrders,
              child: EmptyState(
                title: 'Unable to load orders',
                message: error!,
                icon: Icons.cloud_off_rounded,
                actionLabel: 'Try again',
                onAction: controller.getAvailableOrders,
              ),
            );
          }

          if (orders.isEmpty) {
            return _OrdersMessageList(
              onRefresh: controller.getAvailableOrders,
              child: const EmptyState(
                title: 'No available orders',
                message: 'New delivery requests will appear here.',
                icon: Icons.inventory_2_outlined,
              ),
            );
          }

          final pendingCount = orders
              .where((order) => order.status.toLowerCase() == 'pending')
              .length;
          final bikeCount = orders
              .where((order) => order.vehicleType.toLowerCase() == 'bike')
              .length;
          final cashCount = orders
              .where((order) => order.paymentMethod.toLowerCase() == 'cash')
              .length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  left: getHorizontalSize(20),
                  right: getHorizontalSize(20),
                  top: getVerticalSize(16),
                ),
                child: Row(
                  children: [
                    _StatChip(
                      icon: Icons.inventory_2_outlined,
                      label: 'Pending',
                      value: '$pendingCount',
                      color: _warning,
                    ),
                    SizedBox(width: getHorizontalSize(10)),
                    _StatChip(
                      icon: Icons.two_wheeler_rounded,
                      label: 'Bike',
                      value: '$bikeCount',
                      color: _success,
                    ),
                    SizedBox(width: getHorizontalSize(10)),
                    _StatChip(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Cash',
                      value: '$cashCount',
                      color: _info,
                    ),
                  ],
                ),
              ),
              SizedBox(height: getVerticalSize(8)),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.getAvailableOrders,
                  child: AnimationLimiter(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        getHorizontalSize(16),
                        getVerticalSize(8),
                        getHorizontalSize(16),
                        getVerticalSize(24),
                      ),
                      itemCount: orders.length,
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return AnimationConfiguration.staggeredList(
                          position: index,
                          duration: const Duration(milliseconds: 520),
                          child: SlideAnimation(
                            verticalOffset: 40,
                            curve: Curves.easeOutCubic,
                            child: FadeInAnimation(
                              child: _OrderCard(
                                order: order,
                                isAccepting: controller.isAccepting(order.id),
                                onAccept: () =>
                                    controller.acceptOrder(order.id),
                                headerBlack: appTheme.black,
                                success: _success,
                                danger: _danger,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _OrdersMessageList extends StatelessWidget {
  const _OrdersMessageList({required this.child, required this.onRefresh});

  final Widget child;
  final RefreshCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.65,
            child: child,
          ),
        ],
      ),
    );
  }
}

// ─── Stat Chip ────────────────────────────────────────────────────────────────
class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InfoCard(
        padding: EdgeInsets.symmetric(
          vertical: getVerticalSize(10),
          horizontal: getHorizontalSize(12),
        ),
        color: color.withValues(alpha: 0.08),
        borderRadius: 14,
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1),
        boxShadow: const [],
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            SizedBox(width: getHorizontalSize(6)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: getFontSize(15),
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: getFontSize(10),
                    color: color.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Order Card ───────────────────────────────────────────────────────────────
class _OrderCard extends StatefulWidget {
  final AvailableOrderResponse order;
  final bool isAccepting;
  final VoidCallback onAccept;
  final Color headerBlack;
  final Color success;
  final Color danger;

  const _OrderCard({
    required this.order,
    required this.isAccepting,
    required this.onAccept,
    required this.headerBlack,
    required this.success,
    required this.danger,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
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
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;

    return GestureDetector(
      onTapDown: (_) => _pressController.reverse(),
      onTapUp: (_) {
        _pressController.forward();

        Get.toNamed(AppRoutes.orderDetails, arguments: o.id);
      },
      onTapCancel: () => _pressController.forward(),
      child: AnimatedBuilder(
        animation: _pressController,
        builder: (_, child) =>
            Transform.scale(scale: _pressController.value, child: child),
        child: InfoCard(
          margin: EdgeInsets.only(bottom: getVerticalSize(14)),
          borderRadius: 22,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF000000).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: const Color(0xFF000000).withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  getHorizontalSize(16),
                  getVerticalSize(16),
                  getHorizontalSize(16),
                  0,
                ),
                child: Text(
                  _formatDate(o.createdAt),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: appTheme.black.withValues(alpha: 0.5),
                    fontSize: getFontSize(11),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              // ── Route section ──
              Padding(
                padding: EdgeInsets.fromLTRB(
                  getHorizontalSize(16),
                  getVerticalSize(16),
                  getHorizontalSize(16),
                  0,
                ),
                child: Row(
                  children: [
                    const _RouteTimeline(),
                    SizedBox(width: getHorizontalSize(12)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _RoutePoint(
                            label: 'PICKUP',
                            location: _displayLocation(
                              o.pickupLocation,
                              fallback: 'Pickup location unavailable',
                            ),
                            color: widget.success,
                          ),
                          SizedBox(height: getVerticalSize(18)),
                          _RoutePoint(
                            label: 'DELIVERY',
                            location: _displayLocation(
                              o.deliveryLocation,
                              fallback: 'Destination location unavailable',
                            ),
                            color: widget.danger,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: getVerticalSize(16)),
              Divider(
                height: 1,
                color: const Color(0xFFF0F0F0),
                indent: getHorizontalSize(16),
                endIndent: getHorizontalSize(16),
              ),

              // ── Info chips ──
              Padding(
                padding: EdgeInsets.fromLTRB(
                  getHorizontalSize(16),
                  getVerticalSize(12),
                  getHorizontalSize(16),
                  0,
                ),
                child: Row(
                  children: [
                    _InfoChip(
                      icon: Icons.person_outline_rounded,
                      text: o.receiverName.toString(),
                    ),
                    SizedBox(width: getHorizontalSize(8)),
                    _InfoChip(
                      icon: Icons.account_balance_wallet_outlined,
                      text: o.paymentMethod.toString().toUpperCase(),
                    ),
                    SizedBox(width: getHorizontalSize(8)),
                    _InfoChip(
                      icon: Icons.location_city_rounded,
                      text: o.deliveryScope.toString().replaceAll('_', ' '),
                    ),
                  ],
                ),
              ),

              SizedBox(height: getVerticalSize(14)),

              // ── Footer: amount + accept button ──
              Padding(
                padding: EdgeInsets.fromLTRB(
                  getHorizontalSize(16),
                  0,
                  getHorizontalSize(16),
                  getVerticalSize(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Amount',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: getFontSize(11),
                            color: const Color(0xFFAAAAAA),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Rs. ${(o.totalAmount)}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: getFontSize(22),
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF0F0F0F),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    AppButton(
                      label: 'Accept Order',
                      loadingText: 'Accepting...',
                      isLoading: widget.isAccepting,
                      onPressed: widget.onAccept,
                      backgroundColor: widget.success,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: widget.success,
                      borderRadius: getHorizontalSize(16),
                      padding: EdgeInsets.symmetric(
                        horizontal: getHorizontalSize(24),
                        vertical: getVerticalSize(13),
                      ),
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _displayLocation(String? value, {required String fallback}) {
    final location = value?.trim() ?? '';
    return location.isEmpty ? fallback : location;
  }
}

// ─── Route Timeline ──────────────────────────────────────────────────────────
class _RouteTimeline extends StatelessWidget {
  const _RouteTimeline();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: getHorizontalSize(20),
      height: getVerticalSize(68),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: getVerticalSize(14),
            bottom: getVerticalSize(14),
            child: CustomPaint(
              size: const Size(2, double.infinity),
              painter: const _DashedLinePainter(),
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              width: getSize(12),
              height: getSize(12),
              decoration: const BoxDecoration(
                color: Color(0xFF34C759),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              width: getSize(12),
              height: getSize(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B30),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const dashHeight = 4.0;
    const dashSpace = 3.0;
    double startY = 0;
    final paint = Paint()
      ..color = const Color(0xFFDDDDDD)
      ..strokeWidth = 2;

    while (startY < size.height) {
      canvas.drawLine(Offset(0, startY), Offset(0, startY + dashHeight), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Route Point ─────────────────────────────────────────────────────────────
class _RoutePoint extends StatelessWidget {
  final String label;
  final String location;
  final Color color;

  const _RoutePoint({
    required this.label,
    required this.location,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: getFontSize(10),
            fontWeight: FontWeight.w700,
            color: color,
            letterSpacing: 0.8,
          ),
        ),
        SizedBox(height: getVerticalSize(2)),
        Text(
          location,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: getFontSize(14),
            fontWeight: FontWeight.w600,
            color: const Color(0xFF222222),
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}

// ─── Info Chip ────────────────────────────────────────────────────────────────
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: getHorizontalSize(10),
        vertical: getVerticalSize(6),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F4),
        borderRadius: BorderRadius.circular(getHorizontalSize(10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF666666)),
          SizedBox(width: getHorizontalSize(5)),
          Text(
            text,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: getFontSize(11),
              fontWeight: FontWeight.w600,
              color: const Color(0xFF444444),
            ),
          ),
        ],
      ),
    );
  }
}
