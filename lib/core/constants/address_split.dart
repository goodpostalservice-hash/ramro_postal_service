/// Returns an address that is safe to show to the user.
///
/// Ramro Postal addresses can end in `latitude, longitude`. Google addresses
/// do not follow that contract, so their final comma-separated values must not
/// be removed blindly. A suffix is removed only when it is a valid coordinate
/// pair. It must also match the location's expected coordinates unless
/// structured postal fields already identify it as a Ramro Postal address.
String formatAddressForDisplay(
  String? address, {
  double? expectedLatitude,
  double? expectedLongitude,
  bool hasStructuredPostalParts = false,
  double coordinateTolerance = 0.0001,
}) {
  final normalizedAddress = address?.trim() ?? '';
  if (normalizedAddress.isEmpty) return '';

  final parts = normalizedAddress.split(',');

  // Keep coordinate-only fallbacks visible and preserve short Google
  // addresses exactly as received.
  if (parts.length <= 2) return normalizedAddress;

  final latitude = double.tryParse(parts[parts.length - 2].trim());
  final longitude = double.tryParse(parts.last.trim());
  if (!_isValidCoordinatePair(latitude, longitude)) {
    return normalizedAddress;
  }

  final hasExpectedCoordinates =
      expectedLatitude != null &&
      expectedLatitude.isFinite &&
      expectedLongitude != null &&
      expectedLongitude.isFinite;
  final tolerance = coordinateTolerance.isFinite && coordinateTolerance >= 0
      ? coordinateTolerance
      : 0.0001;

  if (!hasStructuredPostalParts &&
      hasExpectedCoordinates &&
      ((latitude! - expectedLatitude).abs() > tolerance ||
          (longitude! - expectedLongitude).abs() > tolerance)) {
    return normalizedAddress;
  }

  final readableAddress = parts.sublist(0, parts.length - 2).join(',').trim();
  return readableAddress.isEmpty ? normalizedAddress : readableAddress;
}

bool _isValidCoordinatePair(double? latitude, double? longitude) {
  return latitude != null &&
      latitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude != null &&
      longitude.isFinite &&
      longitude >= -180 &&
      longitude <= 180;
}

/// Backward-compatible alias for existing screens.
String splitCoordinateString(String address) =>
    formatAddressForDisplay(address);
