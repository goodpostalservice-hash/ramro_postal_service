String splitCoordinateString(String address) {
  List<String> addressParts = address.split(','); // Split the address by commas
  // Nothing to strip (e.g. empty or already-split name)
  if (addressParts.length < 2) return address;
  // Remove the last two words (latitude and longitude)
  List<String> remainingParts = addressParts.sublist(
    0,
    addressParts.length - 2,
  );
  String result = remainingParts.join(
    ',',
  ); // Join the remaining parts with commas
  return result;
}
