class ProfileResponse {
  int? id;
  String? uuid;
  String? firstName;
  String? lastName;
  String? image;
  String? email;
  String? address;
  String? addressQrPath;
  String? emailVerifiedAt;
  String? countryCode;
  String? phone;
  bool? isPhoneVerified;
  String? currentLatitude;
  String? currentLongitude;
  String? currentCoordinates;
  String? lastCoordinates;
  String? lastLatitude;
  String? lastLongitude;
  String? ipAddress;
  String? lastLoginIp;
  String? lastLoginAt;
  String? userType;
  bool? isOnline;
  String? status;
  String? createdAt;
  String? updatedAt;

  ProfileResponse({
    this.id,
    this.uuid,
    this.firstName,
    this.lastName,
    this.image,
    this.email,
    this.address,
    this.addressQrPath,
    this.emailVerifiedAt,
    this.countryCode,
    this.phone,
    this.isPhoneVerified,
    this.currentLatitude,
    this.currentLongitude,
    this.currentCoordinates,
    this.lastCoordinates,
    this.lastLatitude,
    this.lastLongitude,
    this.ipAddress,
    this.lastLoginIp,
    this.lastLoginAt,
    this.userType,
    this.isOnline,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  ProfileResponse.fromJson(Map<String, dynamic> json) {
    final data = _profilePayload(json);
    id = _asInt(data['id']);
    uuid = _asString(data['uuid']);
    firstName = _asString(data['first_name']);
    lastName = _asString(data['last_name']);
    image = _asString(data['image'], preferredKeys: const ['url', 'path']);
    email = _asString(data['email']);
    address = _asString(
      data['address'],
      preferredKeys: const ['full_address', 'address', 'name'],
    );
    addressQrPath = _asString(data['address_qr_path']);
    emailVerifiedAt = _asString(data['email_verified_at']);
    countryCode = _asString(data['country_code']);
    phone = _asString(data['phone']);
    isPhoneVerified = _asBool(
      data['isPhoneVerified'] ?? data['is_phone_verified'],
    );
    currentLatitude = _asString(data['current_latitude']);
    currentLongitude = _asString(data['current_longitude']);
    currentCoordinates = _asString(data['current_coordinates']);
    lastCoordinates = _asString(data['last_coordinates']);
    lastLatitude = _asString(data['last_latitude']);
    lastLongitude = _asString(data['last_longitude']);
    ipAddress = _asString(data['ip_address']);
    lastLoginIp = _asString(data['last_login_ip']);
    lastLoginAt = _asString(data['last_login_at']);
    userType = _asString(data['user_type']);
    isOnline = _asBool(data['is_online']);
    status = _asString(data['status']);
    createdAt = _asString(data['created_at']);
    updatedAt = _asString(data['updated_at']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['uuid'] = uuid;
    data['first_name'] = firstName;
    data['last_name'] = lastName;
    data['image'] = image;
    data['email'] = email;
    data['address'] = address;
    data['address_qr_path'] = addressQrPath;
    data['email_verified_at'] = emailVerifiedAt;
    data['country_code'] = countryCode;
    data['phone'] = phone;
    data['isPhoneVerified'] = isPhoneVerified;
    data['current_latitude'] = currentLatitude;
    data['current_longitude'] = currentLongitude;
    data['current_coordinates'] = currentCoordinates;
    data['last_coordinates'] = lastCoordinates;
    data['last_latitude'] = lastLatitude;
    data['last_longitude'] = lastLongitude;
    data['ip_address'] = ipAddress;
    data['last_login_ip'] = lastLoginIp;
    data['last_login_at'] = lastLoginAt;
    data['user_type'] = userType;
    data['is_online'] = isOnline;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

Map<String, dynamic> _profilePayload(Map<String, dynamic> json) {
  final rawData = json['data'];
  if (rawData is! Map) return json;

  final data = Map<String, dynamic>.from(rawData);
  final rawUser = data['user'];
  if (rawUser is Map) return Map<String, dynamic>.from(rawUser);
  return data;
}

String? _asString(dynamic value, {List<String> preferredKeys = const []}) {
  if (value == null) return null;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  if (value is Map) {
    for (final key in preferredKeys) {
      final nested = _asString(value[key]);
      if (nested != null && nested.trim().isNotEmpty) return nested;
    }
  }
  return null;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

bool? _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  switch (value?.toString().trim().toLowerCase()) {
    case 'true':
    case '1':
    case 'yes':
      return true;
    case 'false':
    case '0':
    case 'no':
      return false;
  }
  return null;
}
