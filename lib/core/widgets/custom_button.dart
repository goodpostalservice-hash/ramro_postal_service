import 'package:flutter/material.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

enum AppButtonVariant { filled, outlined }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.filled,
    this.isLoading = false,
    this.isEnabled = true,
    this.icon,
    this.borderRadius = 8,
    this.loadingText,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.height,
    this.backgroundColor,
    this.foregroundColor,
    this.disabledBackgroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isEnabled;
  final String? loadingText;
  final Widget? icon;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double? height;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? disabledBackgroundColor;

  // Button is only active if isEnabled is true, it's not loading, and onPressed exists
  bool get _isEffectivelyEnabled =>
      isEnabled && !isLoading && onPressed != null;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
    );

    final child = _ButtonChild(
      label: label,
      isEffectivelyEnabled: _isEffectivelyEnabled,
      isLoading: isLoading,
      loadingText: loadingText,
      icon: icon,
      variant: variant,
      filledForegroundColor: foregroundColor,
    );

    // Common styles applied to both button types
    final commonStyle = ButtonStyle(
      padding: WidgetStateProperty.all(padding),
      minimumSize: WidgetStateProperty.all(Size.zero),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: WidgetStateProperty.all(shape),
      alignment: Alignment.center,
    );

    final Widget button;

    if (variant == AppButtonVariant.outlined) {
      button = OutlinedButton(
        onPressed: _isEffectivelyEnabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor ?? Colors.white,
          foregroundColor: _isEffectivelyEnabled
              ? foregroundColor ?? appTheme.orangeBase
              : appTheme.gray400,
          side: BorderSide(
            color: _isEffectivelyEnabled
                ? foregroundColor ?? appTheme.orange0
                : appTheme.gray200,
            width: 1,
          ),
        ).merge(commonStyle),
        child: child,
      );
    } else {
      button = ElevatedButton(
        onPressed: _isEffectivelyEnabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: _isEffectivelyEnabled
              ? backgroundColor ?? appTheme.orangeBase
              : appTheme.gray500,
          foregroundColor: foregroundColor ?? appTheme.gray25,
          disabledBackgroundColor:
              disabledBackgroundColor ?? backgroundColor ?? appTheme.gray200,
          disabledForegroundColor: appTheme.gray400,
        ).merge(commonStyle),
        child: child,
      );
    }

    // Fill the available width when the parent provides a finite constraint.
    // In horizontal scroll views and other unbounded layouts, retain the
    // button's natural width instead of requesting an infinite size.
    return LayoutBuilder(
      builder: (context, constraints) => AbsorbPointer(
        absorbing: !_isEffectivelyEnabled,
        child: SizedBox(
          width: constraints.hasBoundedWidth ? double.infinity : null,
          height: height,
          child: button,
        ),
      ),
    );
  }
}

class _ButtonChild extends StatelessWidget {
  const _ButtonChild({
    required this.label,
    required this.isEffectivelyEnabled,
    required this.isLoading,
    required this.variant,
    this.loadingText,
    this.icon,
    this.filledForegroundColor,
  });

  final String label;
  final bool isEffectivelyEnabled;
  final bool isLoading;
  final String? loadingText;
  final Widget? icon;
  final AppButtonVariant variant;
  final Color? filledForegroundColor;

  @override
  Widget build(BuildContext context) {
    final TextStyle textStyle;

    if (isLoading && variant == AppButtonVariant.filled) {
      textStyle = CustomTextStyles.bodyLargeButton500.copyWith(
        color: filledForegroundColor ?? appTheme.gray25,
      );
    } else if (!isEffectivelyEnabled && variant == AppButtonVariant.filled) {
      textStyle = CustomTextStyles.bodyLargeButton500.copyWith(
        color: filledForegroundColor ?? appTheme.gray25,
      );
    } else if (!isEffectivelyEnabled) {
      textStyle = CustomTextStyles.bodyLargeButton500.copyWith(
        color: appTheme.gray700,
      );
    } else if (variant == AppButtonVariant.filled) {
      textStyle = CustomTextStyles.bodyLargeButton500.copyWith(
        color: filledForegroundColor ?? appTheme.gray25,
      );
    } else {
      textStyle = CustomTextStyles.bodyLargeButton500Orange;
    }

    final normalContent = _buildNormalContent(textStyle);

    // Keep the normal content in the layout while loading so compact buttons
    // do not shrink when their icon and label are replaced by a spinner.
    if (isLoading) {
      final Color spinnerColor = variant == AppButtonVariant.filled
          ? filledForegroundColor ?? appTheme.gray25
          : appTheme.orangeBase;

      return Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, child: normalContent),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
                ),
              ),
              if (loadingText != null && loadingText!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  loadingText!,
                  textAlign: TextAlign.center,
                  style: textStyle,
                ),
              ],
            ],
          ),
        ],
      );
    }

    return normalContent;
  }

  Widget _buildNormalContent(TextStyle textStyle) {
    if (icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon!,
          const SizedBox(width: 9),
          Flexible(
            child: Text(label, textAlign: TextAlign.center, style: textStyle),
          ),
        ],
      );
    }

    return Text(label, textAlign: TextAlign.center, style: textStyle);
  }
}
