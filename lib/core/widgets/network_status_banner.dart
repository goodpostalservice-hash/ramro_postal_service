import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_exports.dart';
import '../network/network_status_service.dart';

class NetworkStatusBanner extends StatelessWidget {
  const NetworkStatusBanner({required this.child, this.service, super.key});

  final Widget child;
  final NetworkStatusService? service;

  @override
  Widget build(BuildContext context) {
    final statusService =
        service ??
        (Get.isRegistered<NetworkStatusService>()
            ? Get.find<NetworkStatusService>()
            : null);
    if (statusService == null) return child;

    return Stack(
      children: [
        child,
        Obx(() {
          final status = statusService.status.value;
          // Slow requests and timeouts are handled by the networking layer in
          // the background. Only interrupt the user when the device is
          // confirmed to have no network connection.
          if (status != AppNetworkStatus.offline) {
            return const SizedBox.shrink();
          }

          const icon = Icons.cloud_off_rounded;
          const message = 'No internet connection';
          final color = appTheme.gray900;

          return Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              bottom: false,
              child: IgnorePointer(
                child: Container(
                  margin: AppSpacing.symmetric(horizontal: AppSpacing.lg),
                  padding: AppSpacing.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: AppRadius.circular(AppRadius.lg),
                    boxShadow: [
                      BoxShadow(
                        color: appTheme.black.withValues(alpha: 0.12),
                        blurRadius: AppSpacing.md,
                        offset: const Offset(0, AppSpacing.xs),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: AppSizes.iconSm, color: appTheme.white),
                      AppSpacing.horizontalGapSm,
                      Text(
                        message,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: appTheme.white,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
