import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';

import '../../../qr/data/models/generate_qr_request.dart';
import '../../../qr/presentation/controllers/qr_controller.dart';

Future<bool?> generateQRDialog({
  required BuildContext context,
  required String fullAddress,
  required String destinationLatitude,
  required String destinationLongitude,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GenerateQRDialog(
      fullAddress: fullAddress,
      destinationLatitude: destinationLatitude,
      destinationLongitude: destinationLongitude,
    ),
  );
}

class _GenerateQRDialog extends StatefulWidget {
  const _GenerateQRDialog({
    required this.fullAddress,
    required this.destinationLatitude,
    required this.destinationLongitude,
  });

  final String fullAddress;
  final String destinationLatitude;
  final String destinationLongitude;

  @override
  State<_GenerateQRDialog> createState() => _GenerateQRDialogState();
}

class _GenerateQRDialogState extends State<_GenerateQRDialog> {
  final _formKey = GlobalKey<FormState>();
  final _labelController = TextEditingController();
  bool _setAsHome = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  void _onHomeChanged(bool value) {
    setState(() {
      _setAsHome = value;
      _labelController.text = value ? 'Home' : '';
    });
  }

  String get _selectedLabel =>
      _setAsHome ? 'Home' : _labelController.text.trim();

  final addressController = Get.find<QrController>();

  Future<void> _generateQr() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final userType = SStorageUtil.getUserRole();
    if (userType == null || userType.isEmpty) {
      Get.snackbar('Session unavailable', 'Please sign in again.');
      return;
    }

    final request = GenerateQrRequest(
      destinationLatitude: widget.destinationLatitude,
      destinationLognitude: widget.destinationLongitude,
      isStaticRoute: 0,
      userType: userType,
      auth: '1',
      label: _selectedLabel,
      fullAddress: widget.fullAddress,
    );

    final wasGenerated = await addressController.generateqr(request);
    if (mounted && wasGenerated) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      backgroundColor: brand.white,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: AppSpacing.cardInsets,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSizes.avatarMd,
                      height: AppSizes.avatarMd,
                      decoration: BoxDecoration(
                        color: brand.orange25,
                        borderRadius: AppRadius.circular(AppRadius.lg),
                      ),
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        color: brand.orangeBase,
                        size: AppSizes.iconLg,
                      ),
                    ),
                    AppSpacing.horizontalGapMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Generate address QR',
                            style: textTheme.titleMedium?.copyWith(
                              color: brand.gray950,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          AppSpacing.gapXs,
                          Text(
                            'Add a short label so this location is easy to identify.',
                            style: textTheme.bodySmall?.copyWith(
                              color: brand.gray600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppSpacing.gapLg,
                Container(
                  width: double.infinity,
                  padding: AppSpacing.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: brand.gray50,
                    border: Border.all(color: brand.gray200),
                    borderRadius: AppRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: AppSizes.iconMd,
                        color: brand.orangeBase,
                      ),
                      AppSpacing.horizontalGapSm,
                      Expanded(
                        child: Text(
                          widget.fullAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: brand.gray900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.gapLg,
                Text(
                  'Location label',
                  style: textTheme.labelMedium?.copyWith(color: brand.gray900),
                ),
                AppSpacing.gapSm,
                TextFormField(
                  controller: _labelController,
                  readOnly: _setAsHome,
                  textInputAction: TextInputAction.done,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Please enter a location label'
                      : null,
                  onFieldSubmitted: (_) => _generateQr(),
                  style: textTheme.bodyMedium?.copyWith(color: brand.gray950),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Office, shop, warehouse…',
                    hintStyle: textTheme.bodyMedium?.copyWith(
                      color: brand.gray500,
                    ),
                    prefixIcon: Icon(
                      Icons.label_outline_rounded,
                      size: AppSizes.iconMd,
                      color: brand.gray600,
                    ),
                    filled: true,
                    fillColor: _setAsHome ? brand.gray50 : brand.white,
                    contentPadding: AppSpacing.inputContentPadding,
                  ),
                ),
                AppSpacing.gapSm,
                InkWell(
                  onTap: () => _onHomeChanged(!_setAsHome),
                  borderRadius: AppRadius.circular(AppRadius.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: AppSizes.iconLg,
                          height: AppSizes.iconLg,
                          child: Checkbox(
                            value: _setAsHome,
                            onChanged: (value) =>
                                _onHomeChanged(value ?? false),
                          ),
                        ),
                        AppSpacing.horizontalGapSm,
                        Expanded(
                          child: Text(
                            'Use “Home” as the label',
                            style: textTheme.bodyMedium?.copyWith(
                              color: brand.gray700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.gapLg,
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.outlined,
                        height: AppSizes.buttonHeightSm,
                        borderRadius: AppRadius.lg,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    AppSpacing.horizontalGapMd,
                    Obx(
                      () => Expanded(
                        child: AppButton(
                          label: 'Generate QR',
                          isLoading:
                              addressController.isBottomPanelLoading.value,
                          loadingText: 'Generating…',
                          height: AppSizes.buttonHeightSm,
                          borderRadius: AppRadius.lg,
                          icon: Icon(
                            Icons.qr_code_2_rounded,
                            size: AppSizes.iconSm,
                            color: brand.white,
                          ),
                          onPressed: _generateQr,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
