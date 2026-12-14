import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/core/constants/address_split.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/features/common/data/models/location_name_request.dart';

import '../../../common/presentation/controllers/common_controller.dart';
import '../../../home/presentation/controllers/home_controller.dart';

Future<void> showAddressDetailsDialog(
  BuildContext context, {
  String? address,
  String? addressSubtitle,
  required Widget mapPreview,
  required VoidCallback onGetDirection,
  required VoidCallback onPlaceOrder,
  required LatLng destinationLocation,
  VoidCallback? onClose,
}) {
  final driverController = Get.find<HomeController>();
  final locationNameController = Get.find<CommonController>();
  final normalizedAddress = address?.trim() ?? '';
  final hasAddress =
      normalizedAddress.isNotEmpty && !_isCoordinateOnly(normalizedAddress);

  if (hasAddress) {
    driverController.setDestination(
      coordinates: destinationLocation,
      name: splitCoordinateString(normalizedAddress),
      subtitle: addressSubtitle ?? '',
    );
  } else {
    driverController.setDestination(coordinates: destinationLocation, name: '');
    final request = LocationNameRequest(
      latitude: destinationLocation.latitude.toString(),
      longitude: destinationLocation.longitude.toString(),
    );
    locationNameController.getLocationName(
      request,
      showFailure: false,
      fallbackToGoogle: true,
    );
  }

  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Address details',
    barrierColor: Colors.black.withValues(alpha: 0.3),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, __, ___) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return Transform.scale(
        scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved).value,
        child: Opacity(
          opacity: curved.value,
          child: _AddressDetailsCard(
            address: hasAddress ? normalizedAddress : '',
            destinationLocation: destinationLocation,
            mapPreview: mapPreview,
            onGetDirection: onGetDirection,
            onPlaceOrder: onPlaceOrder,
            onClose: onClose ?? () => Navigator.of(ctx).pop(),
          ),
        ),
      );
    },
  );
}

bool _isCoordinateOnly(String value) {
  final normalized = value
      .replaceFirst(RegExp(r'^LatLng\s*\('), '')
      .replaceFirst(RegExp(r'\)\s*$'), '');
  final parts = normalized.split(',').map((part) => part.trim()).toList();
  if (parts.length != 2) return false;

  final latitude = double.tryParse(parts.first);
  final longitude = double.tryParse(parts.last);
  return latitude != null &&
      longitude != null &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;
}

class _AddressDetailsCard extends StatelessWidget {
  const _AddressDetailsCard({
    required this.address,
    required this.mapPreview,
    required this.onGetDirection,
    required this.onPlaceOrder,
    required this.onClose,
    required this.destinationLocation,
  });

  final String address;
  final Widget mapPreview;
  final LatLng destinationLocation;
  final VoidCallback onPlaceOrder;
  final VoidCallback onGetDirection;
  final VoidCallback onClose;

  Color get _bg => appTheme.gray25;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 30,
                    spreadRadius: 0,
                    offset: Offset(0, 10),
                    color: Color(0x1A000000),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _bg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.place,
                          size: 16,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Address details',
                          style: CustomTextStyles.bodySmallGray12_400,
                        ),
                      ),
                      InkWell(
                        onTap: onClose,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _bg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),

                  Obx(() {
                    final value =
                        Get.find<HomeController>().myDestinationName.value;

                    if (value.trim().isEmpty) {
                      return Container(
                        height: 24.0,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: appTheme.gray100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }

                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: CustomTextStyles.bodyLargeblack500,
                      ),
                    );
                  }),
                  const SizedBox(height: 8.0),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 16 / 10, // similar proportion as screenshot
                      // A native GoogleMap here stops Flutter painting the
                      // button below it on iOS (liteMode is Android-only),
                      // so iOS gets a static image instead.
                      child: Platform.isIOS
                          ? _StaticMapPreview(location: destinationLocation)
                          : GoogleMap(
                              liteModeEnabled: true,
                              zoomControlsEnabled: false,
                              mapToolbarEnabled: false,
                              initialCameraPosition: CameraPosition(
                                zoom: 17.0,
                                target: LatLng(
                                  destinationLocation.latitude,
                                  destinationLocation.longitude,
                                ),
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: 'Get direction',
                        onPressed: onGetDirection,
                        isEnabled:
                            Get.find<HomeController>()
                                .myDestinationName
                                .value
                                .isNotEmpty
                            ? true
                            : false,
                        icon: SvgPicture.asset(Assets.navigation),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StaticMapPreview extends StatelessWidget {
  const _StaticMapPreview({required this.location});

  final LatLng location;

  @override
  Widget build(BuildContext context) {
    final coords = '${location.latitude},${location.longitude}';
    final url =
        'https://maps.googleapis.com/maps/api/staticmap'
        '?center=$coords&zoom=17&size=640x400&scale=2'
        '&markers=color:red%7C$coords'
        '&key=${dotenv.get('GOOGLE_MAP_API_KEY', fallback: '')}';

    final placeholder = Container(
      color: appTheme.gray100,
      alignment: Alignment.center,
      child: Icon(Icons.place, color: appTheme.orangeBase, size: 32),
    );

    return Image.network(
      url,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : placeholder,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}
