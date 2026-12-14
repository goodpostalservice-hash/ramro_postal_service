import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/widgets/custom_app_widget.dart';
import 'package:ramro_postal_service/core/widgets/data_freshness_notice.dart';
import 'package:ramro_postal_service/core/widgets/empty_state.dart';
import 'package:ramro_postal_service/core/widgets/error_state.dart';
import 'package:ramro_postal_service/core/widgets/loading_state.dart';
import 'package:ramro_postal_service/features/common/data/models/location_data_response.dart';
import 'package:ramro_postal_service/features/common/domain/services/location_details_resolver.dart';
import 'package:ramro_postal_service/features/qr/data/models/delete_qr_request.dart';
import 'package:ramro_postal_service/features/qr/data/models/my_qr_response.dart';

import '../../../search/presentation/bindings/show_search_on_map_binding.dart';
import '../../../search/presentation/pages/show_search_on_map_screen.dart';
import '../controllers/qr_controller.dart';
import '../controllers/qr_share_service.dart';

class MyQRScreen extends StatefulWidget {
  const MyQRScreen({super.key});

  @override
  State<MyQRScreen> createState() => _MyQRScreenState();
}

class _MyQRScreenState extends State<MyQRScreen> {
  final QrController controller = Get.find<QrController>();
  final LocationDetailsResolver _locationDetailsResolver =
      Get.find<LocationDetailsResolver>();
  final QrShareService _shareService = const QrShareService();

  /// Tracks the ID of the QR currently being deleted, so only its
  /// delete button shows a spinner instead of all of them.
  final Rxn<dynamic> _deletingId = Rxn<dynamic>();
  final RxBool _isOpeningMap = false.obs;
  final RxBool _isSharingQr = false.obs;
  final RxBool _showShareProgress = false.obs;
  Timer? _shareProgressTimer;
  int _mapLookupGeneration = 0;

  static const String _kBaseUrl = 'https://ramropostalservice.com';

  @override
  void dispose() {
    _shareProgressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: backAppBar("Generated QR".toUpperCase(), context),
      body: Obx(() {
        final snapshot = controller.qrSnapshot.value;
        final error = controller.qrLoadError.value;
        if (snapshot == null && error != null) {
          return ErrorState(
            title: 'Could not load your QR codes',
            message: error,
            onRetry: () => controller.getmyqr(forceRefresh: true),
          );
        }
        if (snapshot == null) return const LoadingState();
        return RefreshIndicator(
          onRefresh: () => controller.getmyqr(forceRefresh: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (snapshot.isStale)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: AppSpacing.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: DataFreshnessNotice(
                      snapshot: snapshot,
                      onRetry: () => controller.getmyqr(forceRefresh: true),
                    ),
                  ),
                ),
              if (controller.qrList.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    title: 'No QR codes yet',
                    message:
                        'Your generated address QR codes will appear here.',
                    icon: Icons.qr_code_rounded,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(7),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, index) => _buildQrItem(controller.qrList[index]),
                      childCount: controller.qrList.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // QR LIST ITEM
  // ─────────────────────────────────────────────────────────────────────
  Widget _buildQrItem(MyQRResponse item) {
    final label = item.label?.trim();
    final fullAddress = item.fullAddress?.trim();
    final hasLabel = label != null && label.isNotEmpty;
    final hasFullAddress = fullAddress != null && fullAddress.isNotEmpty;
    final qrUrl = _buildQrUrl(item.qrcodePath);

    return InkWell(
      onTap: () => _showQrPreview(
        item: item,
        label: label,
        fullAddress: fullAddress,
        hasLabel: hasLabel,
        hasFullAddress: hasFullAddress,
        qrUrl: qrUrl,
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: appTheme.gray25,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: appTheme.gray200),
        ),
        child: Row(
          children: [
            /// QR thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SvgPicture.network(
                qrUrl,
                height: 60,
                width: 60,
                fit: BoxFit.cover,
                placeholderBuilder: (_) => const SizedBox(
                  height: 60,
                  width: 60,
                  child: Center(
                    child: SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.qr_code, size: 40),
              ),
            ),
            const SizedBox(width: 12),

            /// Text info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasLabel ? label : 'QR Code',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CustomTextStyles.bodyMediumBlack_14_500,
                  ),
                  if (hasFullAddress) ...[
                    const SizedBox(height: 4),
                    Text(
                      fullAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: CustomTextStyles.bodySmallGray800_12_400,
                    ),
                  ],
                ],
              ),
            ),

            /// ACTION (Delete Button)
            Obx(() {
              // Check if THIS specific item is currently being deleted
              final isDeletingThis = _deletingId.value == item.id;
              final canDelete = controller.qrSnapshot.value?.isStale != true;

              return IconButton(
                tooltip: canDelete
                    ? 'Delete QR Code'
                    : 'Refresh QR codes before deleting',
                icon: isDeletingThis
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors
                              .red, // Makes the spinner visible and matches the delete color
                        ),
                      )
                    : Icon(
                        Icons.delete,
                        color: canDelete ? Colors.red : appTheme.gray400,
                      ),
                // Disable button if this item is deleting, otherwise trigger confirmation
                onPressed: isDeletingThis || !canDelete
                    ? null
                    : () => _confirmDelete(
                        itemId: item.id,
                        label: hasLabel ? label : '',
                      ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete({
    required dynamic itemId,
    required String label,
  }) async {
    if (itemId == null) return;

    // Show confirmation dialog
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete QR Code?'),
        content: Text(
          label.isEmpty
              ? 'Are you sure you want to delete this QR Code? This action cannot be undone.'
              : 'Are you sure you want to delete "$label"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: const Text('Delete'),
          ),
        ],
      ),
      barrierDismissible: true,
    );

    // If user cancelled, do nothing
    if (confirmed != true) return;

    // Set the deleting ID for this specific item (Triggers the Obx to show spinner)
    _deletingId.value = itemId;

    try {
      // Await the actual deletion from the controller
      await controller.deleteQr(DeleteQrRequest(qrcode_id: itemId));
    } finally {
      // Clear the spinner state
      if (_deletingId.value == itemId) {
        _deletingId.value = null;
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // QR PREVIEW DIALOG
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _showQrPreview({
    required MyQRResponse item,
    required String? label,
    required String? fullAddress,
    required bool hasLabel,
    required bool hasFullAddress,
    required String qrUrl,
  }) async {
    _isOpeningMap.value = false;
    _isSharingQr.value = false;
    _showShareProgress.value = false;

    await Get.dialog<void>(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: getPadding(left: 16, right: 16, top: 12, bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "QR Preview",
                      textAlign: TextAlign.center,
                      style: CustomTextStyles.titleMediumBlack18_500,
                    ),
                  ),
                  InkWell(
                    onTap: Get.back,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: getPadding(all: 6),
                      child: Icon(
                        Icons.close,
                        size: getSize(22),
                        color: appTheme.black900,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: getVerticalSize(16)),

              // Label & address (if present)
              if (hasLabel || hasFullAddress) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasLabel)
                        Text(
                          label!,
                          style: CustomTextStyles.bodyMediumBlack_14_500,
                        ),
                      if (hasFullAddress) ...[
                        if (hasLabel) const SizedBox(height: 4),
                        Text(
                          fullAddress!,
                          style: CustomTextStyles.bodySmallGray800_12_400,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: getVerticalSize(16)),
              ],

              // QR image
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SvgPicture.network(
                  qrUrl,
                  height: getSize(200),
                  width: getSize(200),
                  fit: BoxFit.cover,
                  placeholderBuilder: (_) => SizedBox(
                    height: getSize(200),
                    width: getSize(200),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.qr_code,
                    size: getSize(100),
                    color: appTheme.gray600,
                  ),
                ),
              ),
              SizedBox(height: getVerticalSize(16)),

              // Actions
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    Obx(
                      () => AppButton(
                        label: "Show in Map",
                        variant: AppButtonVariant.outlined,
                        icon: Icon(Icons.map_outlined, size: getSize(18)),
                        isLoading: _isOpeningMap.value,
                        isEnabled: !_showShareProgress.value,
                        loadingText: 'Finding address...',
                        onPressed: () => _openMap(item, fullAddress, label),
                      ),
                    ),
                    SizedBox(width: getHorizontalSize(12)),
                    Obx(
                      () => AppButton(
                        label: "Share",
                        variant: AppButtonVariant.filled,
                        icon: Icon(
                          Icons.ios_share_rounded,
                          size: getSize(18),
                          color: appTheme.gray25,
                        ),
                        isLoading: _showShareProgress.value,
                        isEnabled: !_isOpeningMap.value,
                        onPressed: () => _shareQr(qrUrl),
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

    _mapLookupGeneration++;
    _isOpeningMap.value = false;
    _isSharingQr.value = false;
    _shareProgressTimer?.cancel();
    _showShareProgress.value = false;
  }

  Future<void> _shareQr(String qrUrl) async {
    if (_isSharingQr.value || _isOpeningMap.value) return;

    _isSharingQr.value = true;
    _shareProgressTimer?.cancel();
    _shareProgressTimer = Timer(const Duration(milliseconds: 400), () {
      if (_isSharingQr.value) _showShareProgress.value = true;
    });
    try {
      await _shareService.shareRemoteQrAsStyledCard(
        imageUrl: qrUrl,
        logoAssetPath: AppAssets.iconsLogo,
        caption: 'Scan to view the address',
      );
    } catch (error) {
      debugPrint('Failed to share QR location: $error');
      if (mounted) {
        Get.snackbar(
          'Unable to share',
          'Could not prepare the QR code. Check your connection and try again.',
        );
      }
    } finally {
      _shareProgressTimer?.cancel();
      _isSharingQr.value = false;
      _showShareProgress.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // OPEN MAP
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _openMap(
    MyQRResponse item,
    String? fullAddress,
    String? label,
  ) async {
    if (_isOpeningMap.value || _isSharingQr.value) return;

    final latitude = double.tryParse(item.destinationLatitude ?? '');
    final longitude = double.tryParse(item.destinationLongitude ?? '');

    if (latitude == null || longitude == null) {
      Get.snackbar('Error', 'QR location data is missing');
      return;
    }

    final lookupGeneration = ++_mapLookupGeneration;
    _isOpeningMap.value = true;

    LocationData? addressData;
    try {
      addressData = (await _locationDetailsResolver.resolve(
        latitude: latitude,
        longitude: longitude,
      ))?.data;
    } catch (_) {
      // Coordinates and the QR's saved address remain valid fallbacks.
    }

    if (!mounted || lookupGeneration != _mapLookupGeneration) return;

    final resolvedAddress = _firstNonBlank([
      addressData?.fullAddressDetail,
      addressData?.locationName,
      fullAddress,
      label,
      'QR Location',
    ]);

    _isOpeningMap.value = false;
    if (Get.isDialogOpen == true) Get.back();

    await Get.to(
      () => ShowSearchOnMapScreen(
        addressId: addressData?.id,
        latitude: latitude,
        longitude: longitude,
        address: resolvedAddress,
        houseno: addressData?.houseNum?.trim() ?? '',
        street: addressData?.street?.trim() ?? '',
        zone: addressData?.zone?.trim() ?? '',
        sub: addressData?.subZone?.trim() ?? '',
        locationName: _firstNonBlank([addressData?.locationName, label]),
      ),
      binding: ShowSearchOnMapBinding(),
    );
  }

  String _firstNonBlank(Iterable<Object?> values) {
    for (final value in values) {
      final normalized = value?.toString().trim() ?? '';
      if (normalized.isNotEmpty) return normalized;
    }
    return '';
  }

  String _buildQrUrl(String? path) {
    final trimmedPath = path?.trim() ?? '';
    if (trimmedPath.startsWith('http://') ||
        trimmedPath.startsWith('https://')) {
      return trimmedPath;
    }

    final relativePath = trimmedPath.replaceFirst(RegExp(r'^/+'), '');
    return '$_kBaseUrl/$relativePath';
  }
}
