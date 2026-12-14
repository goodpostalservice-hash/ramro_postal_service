import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../design_system/design_system.dart';
import '../design_system/styles/custom_text_styles.dart';

enum AppSnackbarType { success, error, warning, info, offline }

class AppSnackbar {
  AppSnackbar._();

  static void success(
    String message, {
    String title = 'Success',
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    message,
    title: title,
    type: AppSnackbarType.success,
    context: context,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  static void error(
    String message, {
    String title = 'Something went wrong',
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    message,
    title: title,
    type: AppSnackbarType.error,
    context: context,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: const Duration(seconds: 5),
  );

  static void warning(
    String message, {
    String title = 'Please check',
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    message,
    title: title,
    type: AppSnackbarType.warning,
    context: context,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  static void info(
    String message, {
    String title = 'Heads up',
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
  }) => show(
    message,
    title: title,
    type: AppSnackbarType.info,
    context: context,
    actionLabel: actionLabel,
    onAction: onAction,
  );

  static void offline({BuildContext? context}) => show(
    'Check your connection and try again.',
    title: 'No internet connection',
    type: AppSnackbarType.offline,
    context: context,
    duration: const Duration(seconds: 5),
  );

  static void show(
    String message, {
    required AppSnackbarType type,
    String? title,
    BuildContext? context,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final resolvedContext = context ?? Get.context ?? Get.key.currentContext;
    if (resolvedContext == null || message.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(resolvedContext);
    if (messenger == null) return;

    final palette = _SnackbarPalette.from(resolvedContext, type);
    final hasAction =
        actionLabel?.trim().isNotEmpty == true && onAction != null;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          dismissDirection: DismissDirection.horizontal,
          backgroundColor: resolvedContext.brand.white,
          elevation: 8,
          padding: AppSpacing.all(AppSpacing.none),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
          content: Container(
            decoration: BoxDecoration(
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: resolvedContext.brand.gray200),
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(width: AppSpacing.xs, color: palette.accent),
                  Expanded(
                    child: Padding(
                      padding: AppSpacing.all(AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: AppSpacing.colossal,
                            height: AppSpacing.colossal,
                            decoration: BoxDecoration(
                              color: palette.container,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              palette.icon,
                              size: AppSizes.iconMd,
                              color: palette.foreground,
                            ),
                          ),
                          AppSpacing.horizontalGapMd,
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (title?.trim().isNotEmpty == true) ...[
                                  Text(
                                    title!.trim(),
                                    style: CustomTextStyles.titleSmallBlack
                                        .copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  AppSpacing.gapXs,
                                ],
                                Text(
                                  message.trim(),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: CustomTextStyles.bodyMediumGray600,
                                ),
                                if (hasAction) ...[
                                  AppSpacing.gapSm,
                                  GestureDetector(
                                    onTap: () {
                                      messenger.hideCurrentSnackBar();
                                      onAction();
                                    },
                                    child: Text(
                                      actionLabel!.trim(),
                                      style: CustomTextStyles
                                          .bodyMediumBlack_14_500
                                          .copyWith(color: palette.accent),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          AppSpacing.horizontalGapSm,
                          Semantics(
                            button: true,
                            label: 'Dismiss notification',
                            child: InkWell(
                              onTap: messenger.hideCurrentSnackBar,
                              borderRadius: AppRadius.chipRadius,
                              child: Padding(
                                padding: AppSpacing.all(AppSpacing.xs),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: AppSizes.iconSm,
                                  color: resolvedContext.brand.gray500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}

class _SnackbarPalette {
  const _SnackbarPalette({
    required this.accent,
    required this.container,
    required this.foreground,
    required this.icon,
  });

  final Color accent;
  final Color container;
  final Color foreground;
  final IconData icon;

  factory _SnackbarPalette.from(BuildContext context, AppSnackbarType type) {
    final semantic = context.semantic;
    return switch (type) {
      AppSnackbarType.success => _SnackbarPalette(
        accent: semantic.success,
        container: semantic.successContainer,
        foreground: semantic.onSuccessContainer,
        icon: Icons.check_rounded,
      ),
      AppSnackbarType.error => _SnackbarPalette(
        accent: semantic.danger,
        container: semantic.dangerContainer,
        foreground: semantic.onDangerContainer,
        icon: Icons.close_rounded,
      ),
      AppSnackbarType.warning => _SnackbarPalette(
        accent: semantic.warning,
        container: semantic.warningContainer,
        foreground: semantic.onWarningContainer,
        icon: Icons.priority_high_rounded,
      ),
      AppSnackbarType.info => _SnackbarPalette(
        accent: context.brand.orangeBase,
        container: context.brand.orange25,
        foreground: context.brand.orange500,
        icon: Icons.info_outline_rounded,
      ),
      AppSnackbarType.offline => _SnackbarPalette(
        accent: context.brand.gray900,
        container: context.brand.gray100,
        foreground: context.brand.gray900,
        icon: Icons.cloud_off_outlined,
      ),
    };
  }
}
