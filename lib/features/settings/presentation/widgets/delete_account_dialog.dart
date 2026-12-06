import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../controllers/settings_controller.dart';

Future<bool?> showDeleteAccountDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const DeleteAccountDialog(),
  );
}

class DeleteAccountDialog extends StatelessWidget {
  const DeleteAccountDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SettingsController>();

    return Dialog(
      backgroundColor: appTheme.gray25,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: appTheme.errorColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_forever_outlined,
                color: appTheme.errorColor,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Delete Account',
              textAlign: TextAlign.center,
              style: CustomTextStyles.bodyLargeButton500.copyWith(
                color: appTheme.gray900,
                fontSize: 20.0,
              ),
            ),
            const SizedBox(height: 8),

            Text(
              'Are you sure you want to permanently delete your account? This action cannot be undone and all your data will be removed.',
              textAlign: TextAlign.center,
              style: CustomTextStyles.bodyLargeButton500.copyWith(
                color: appTheme.gray500,
                fontSize: 14.0,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: Obx(
                    () => AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.outlined,
                      height: 44,
                      isEnabled: !controller.isDeletingAccount.value,
                      onPressed: () {
                        Navigator.of(context).pop(false);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(
                    () => AppButton(
                      label: 'Delete',
                      variant: AppButtonVariant.filled,
                      height: 44,
                      isLoading: controller.isDeletingAccount.value,
                      onPressed: controller.deleteMyAccount,
                    ),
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
