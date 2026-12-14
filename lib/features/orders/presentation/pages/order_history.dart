import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/models/data_snapshot.dart';
import '../../../../core/storage/storage_util.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/data_freshness_notice.dart';
import '../../data/models/order_history_response.dart';
import '../controllers/order_history_controller.dart';
import '../widgets/order_cards.dart';

enum _HistoryFilter { all, active, completed, cancelled }

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late final OrderHistoryController controller;
  _HistoryFilter selectedFilter = _HistoryFilter.all;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OrderHistoryController>();
  }

  List<Orders> _filtered(List<Orders> orders) {
    return orders.where((order) {
      final status = order.status?.trim().toLowerCase() ?? 'pending';
      return switch (selectedFilter) {
        _HistoryFilter.all => true,
        _HistoryFilter.active =>
          status == 'pending' || status == 'accepted' || status == 'picked_up',
        _HistoryFilter.completed =>
          status == 'completed' || status == 'delivered',
        _HistoryFilter.cancelled =>
          status == 'cancelled' || status == 'canceled',
      };
    }).toList();
  }

  Future<void> _refreshHistory() {
    return controller.getOrderHistory(forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = SStorageUtil.getUserRole() == 'driver';
    return Scaffold(
      backgroundColor: context.brand.gray25,
      appBar: AppBar(
        backgroundColor: appTheme.white,
        elevation: 0.5,
        centerTitle: false,
        titleSpacing: AppSpacing.screenHorizontal,
        iconTheme: IconThemeData(color: appTheme.black),
        title: Text(
          isDriver ? 'Orders History' : 'My Orders',
          style: CustomTextStyles.titleLargeBlack20_500,
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          final allOrders = controller.orders;
          final visibleOrders = _filtered(allOrders);
          final error = controller.errorMessage.value;
          final snapshot = controller.snapshot.value;

          if (controller.isLoading.value && allOrders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (error?.trim().isNotEmpty == true &&
              allOrders.isEmpty &&
              snapshot == null) {
            return _RefreshableState(
              onRefresh: _refreshHistory,
              child: EmptyState(
                title: 'Unable to load orders',
                message: error,
                icon: Icons.cloud_off_rounded,
                actionLabel: 'Try again',
                onAction: _refreshHistory,
              ),
            );
          }

          if (allOrders.isEmpty) {
            return _RefreshableState(
              onRefresh: _refreshHistory,
              child: _HistoryStateContent(
                snapshot: snapshot,
                onRetry: _refreshHistory,
                child: const EmptyState(
                  title: 'No order history yet',
                  message:
                      'Your deliveries will appear here after you place an order.',
                  icon: Icons.inventory_2_outlined,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshHistory,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                if (snapshot?.isStale == true)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.lg,
                      AppSpacing.screenHorizontal,
                      AppSpacing.none,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: DataFreshnessNotice(
                        snapshot: snapshot,
                        onRetry: _refreshHistory,
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.lg,
                    AppSpacing.screenHorizontal,
                    AppSpacing.none,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _HistoryOverview(orders: allOrders),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xl),
                    child: _Filters(
                      selected: selectedFilter,
                      onChanged: (value) =>
                          setState(() => selectedFilter = value),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.xl,
                    AppSpacing.screenHorizontal,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Text(
                          _filterTitle(selectedFilter),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: context.brand.gray950,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        AppSpacing.horizontalGapSm,
                        Container(
                          padding: AppSpacing.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: context.brand.gray100,
                            borderRadius: AppRadius.chipRadius,
                          ),
                          child: Text(
                            '${visibleOrders.length}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: context.brand.gray700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (visibleOrders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      title: 'No ${_filterTitle(selectedFilter).toLowerCase()}',
                      message: 'Orders matching this status will appear here.',
                      icon: Icons.filter_list_off_rounded,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.sm,
                      AppSpacing.screenHorizontal,
                      AppSpacing.xxl,
                    ),
                    sliver: SliverList.separated(
                      itemCount: visibleOrders.length,
                      separatorBuilder: (_, __) => AppSpacing.gapMd,
                      itemBuilder: (context, index) {
                        final order = visibleOrders[index];
                        return OrderCard(
                          order: order,
                          isDriver: isDriver,
                          onTap: () => Get.toNamed(
                            AppRoutes.orderDetails,
                            arguments: order.id,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  String _filterTitle(_HistoryFilter filter) => switch (filter) {
    _HistoryFilter.all => 'All orders',
    _HistoryFilter.active => 'Active orders',
    _HistoryFilter.completed => 'Completed orders',
    _HistoryFilter.cancelled => 'Cancelled orders',
  };
}

class _HistoryOverview extends StatelessWidget {
  const _HistoryOverview({required this.orders});
  final List<Orders> orders;

  @override
  Widget build(BuildContext context) {
    final completed = orders.where((order) {
      final status = order.status?.toLowerCase();
      return status == 'completed' || status == 'delivered';
    }).length;
    final active = orders.where((order) {
      final status = order.status?.toLowerCase();
      return status == 'pending' ||
          status == 'accepted' ||
          status == 'picked_up';
    }).length;

    return Container(
      padding: AppSpacing.cardInsets,
      decoration: BoxDecoration(
        color: context.brand.gray950,
        borderRadius: AppRadius.circular(AppRadius.xxl),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow,
            blurRadius: AppSpacing.xxl,
            offset: const Offset(AppSpacing.none, AppSpacing.sm),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DELIVERY OVERVIEW',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.brand.gray400,
              letterSpacing: AppSpacing.xxs,
            ),
          ),
          AppSpacing.gapLg,
          Row(
            children: [
              _OverviewMetric(label: 'Total orders', value: orders.length),
              Container(
                width: AppSizes.dividerThickness,
                height: AppSpacing.colossal,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                color: context.brand.gray800,
              ),
              _OverviewMetric(label: 'Active', value: active),
              Container(
                width: AppSizes.dividerThickness,
                height: AppSpacing.colossal,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                color: context.brand.gray800,
              ),
              _OverviewMetric(label: 'Completed', value: completed),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: context.brand.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        AppSpacing.gapXs,
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.brand.gray400),
        ),
      ],
    ),
  );
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onChanged});
  final _HistoryFilter selected;
  final ValueChanged<_HistoryFilter> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSizes.buttonHeightSm,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      itemCount: _HistoryFilter.values.length,
      separatorBuilder: (_, __) => AppSpacing.horizontalGapSm,
      itemBuilder: (context, index) {
        final filter = _HistoryFilter.values[index];
        final selectedNow = selected == filter;
        return ChoiceChip(
          showCheckmark: false,
          selected: selectedNow,
          onSelected: (_) => onChanged(filter),
          label: Text(_label(filter)),
          labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selectedNow ? context.brand.white : context.brand.gray700,
          ),
          selectedColor: context.brand.gray950,
          backgroundColor: context.brand.white,
          side: BorderSide(
            color: selectedNow ? context.brand.gray950 : context.brand.gray200,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.chipRadius),
          padding: AppSpacing.symmetric(horizontal: AppSpacing.md),
        );
      },
    ),
  );

  String _label(_HistoryFilter filter) => switch (filter) {
    _HistoryFilter.all => 'All',
    _HistoryFilter.active => 'Active',
    _HistoryFilter.completed => 'Completed',
    _HistoryFilter.cancelled => 'Cancelled',
  };
}

class _RefreshableState extends StatelessWidget {
  const _RefreshableState({required this.child, required this.onRefresh});
  final Widget child;
  final RefreshCallback onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.sizeOf(context).height * .65, child: child),
      ],
    ),
  );
}

class _HistoryStateContent extends StatelessWidget {
  const _HistoryStateContent({
    required this.snapshot,
    required this.onRetry,
    required this.child,
  });

  final DataSnapshot<OrderHistoryResponse>? snapshot;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (snapshot?.isStale == true)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
            AppSpacing.screenHorizontal,
            AppSpacing.none,
          ),
          child: DataFreshnessNotice(snapshot: snapshot, onRetry: onRetry),
        ),
      Expanded(child: child),
    ],
  );
}
