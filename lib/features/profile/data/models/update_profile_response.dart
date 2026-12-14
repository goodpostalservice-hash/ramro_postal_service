class UpdateProfileResponse {
  bool? success;
  String? message;
  ProfileUpdateData? data;

  UpdateProfileResponse({this.success, this.message, this.data});

  /// Builds the result of an update request whose HTTP status was successful.
  /// Some profile upload endpoints return 200/204 with no response body.
  factory UpdateProfileResponse.fromSuccessfulPayload(dynamic payload) {
    final isEmptyString =
        payload is String &&
        (payload.trim().isEmpty || payload.trim().toLowerCase() == 'null');
    final isEmptyMap = payload is Map && payload.isEmpty;
    if (payload == null || isEmptyString || isEmptyMap) {
      return UpdateProfileResponse(
        success: true,
        message: 'Profile updated successfully.',
      );
    }

    if (payload is Map) {
      return UpdateProfileResponse.fromJson(Map<String, dynamic>.from(payload));
    }

    throw const FormatException('Invalid profile update response');
  }

  UpdateProfileResponse.fromJson(Map<String, dynamic> json) {
    success = _asBool(json['success']);
    message = json['message']?.toString();
    final rawData = json['data'];
    if (rawData is Map) {
      final dataMap = Map<String, dynamic>.from(rawData);
      final rawUser = dataMap['user'];
      data = ProfileUpdateData.fromJson(
        rawUser is Map ? Map<String, dynamic>.from(rawUser) : dataMap,
      );
    }
  }
}

class ProfileUpdateData {
  int? id;
  String? firstName;
  String? lastName;
  String? email;
  String? phone;
  bool? isPhoneVerified;
  DateTime? emailVerifiedAt;
  String? image;
  String? address;
  String? dateOfBirth;
  String? gender;
  String? createdAt;
  String? updatedAt;

  ProfileUpdateData({
    this.id,
    this.firstName,
    this.lastName,
    this.email,
    this.phone,
    this.isPhoneVerified,
    this.emailVerifiedAt,
    this.image,
    this.address,
    this.dateOfBirth,
    this.gender,
    this.createdAt,
    this.updatedAt,
  });

  ProfileUpdateData.fromJson(Map<String, dynamic> json) {
    id = _asInt(json['id']);
    firstName = _asString(json['first_name']);
    lastName = _asString(json['last_name']);
    email = _asString(json['email']);
    phone = _asString(json['phone']);
    isPhoneVerified = _asBool(
      json['isPhoneVerified'] ?? json['is_phone_verified'],
    );
    emailVerifiedAt = _asDateTime(json['email_verified_at']);
    image = _asString(json['image'], preferredKeys: const ['url', 'path']);
    address = _asString(
      json['address'],
      preferredKeys: const ['full_address', 'address', 'name'],
    );
    dateOfBirth = _asString(json['date_of_birth']);
    gender = _asString(json['gender']);
    createdAt = _asString(json['created_at']);
    updatedAt = _asString(json['updated_at']);
  }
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

DateTime? _asDateTime(dynamic value) {
  if (value is DateTime) return value;
  return DateTime.tryParse(value?.toString() ?? '');
}
