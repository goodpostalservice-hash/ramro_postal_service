import '../../../../core/models/api_response_metadata.dart';

class LoginResponse extends ApiResponseMetadata {
  final bool? isVerified;
  final Data? data;
  final Verification? verification;

  const LoginResponse({
    super.success,
    super.message,
    super.errorCode,
    super.errors,
    this.isVerified,
    this.data,
    this.verification,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final metadata = ApiResponseMetadata.fromJson(json);
    final rawIsVerified = json['is_verified'] ?? json['is_verifies'];
    final responseData = json['data'];
    final verificationData = json['verification'];

    return LoginResponse(
      success: metadata.success,
      message: metadata.message,
      errorCode: metadata.errorCode,
      errors: metadata.errors,
      isVerified: rawIsVerified is bool ? rawIsVerified : null,
      data: responseData is Map
          ? Data.fromJson(_stringKeyedMap(responseData))
          : null,
      verification: verificationData is Map
          ? Verification.fromJson(_stringKeyedMap(verificationData))
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    data['is_verified'] = isVerified;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    if (verification != null) {
      data['verification'] = verification!.toJson();
    }
    return data;
  }
}

class Data {
  User? user;
  String? token;

  Data({this.user, this.token});

  Data.fromJson(Map<String, dynamic> json) {
    final responseUser = json['user'];
    user = responseUser is Map
        ? User.fromJson(_stringKeyedMap(responseUser))
        : null;
    token = json['token'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (user != null) {
      data['user'] = user!.toJson();
    }
    data['token'] = token;
    return data;
  }
}

class User {
  int? id;
  String? uuid;
  String? macAddress;
  bool? iskycVerified;
  String? firstName;
  String? lastName;
  String? image;
  String? email;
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

  User({
    this.id,
    this.uuid,
    this.macAddress,
    this.iskycVerified,
    this.firstName,
    this.lastName,
    this.image,
    this.email,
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

  User.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    uuid = json['uuid'];
    macAddress = json['mac_address'];
    iskycVerified = json['iskyc_verified'];
    firstName = json['first_name'];
    lastName = json['last_name'];
    image = json['image'];
    email = json['email'];
    emailVerifiedAt = json['email_verified_at'];
    countryCode = json['country_code'];
    phone = json['phone'];
    isPhoneVerified = json['isPhoneVerified'];
    currentLatitude = json['current_latitude'];
    currentLongitude = json['current_longitude'];
    currentCoordinates = json['current_coordinates'];
    lastCoordinates = json['last_coordinates'];
    lastLatitude = json['last_latitude'];
    lastLongitude = json['last_longitude'];
    ipAddress = json['ip_address'];
    lastLoginIp = json['last_login_ip'];
    lastLoginAt = json['last_login_at'];
    userType = json['user_type'];
    isOnline = json['is_online'];
    status = json['status'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['uuid'] = uuid;
    data['mac_address'] = macAddress;
    data['iskyc_verified'] = iskycVerified;
    data['first_name'] = firstName;
    data['last_name'] = lastName;
    data['image'] = image;
    data['email'] = email;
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

class Verification {
  bool? phone;
  bool? kyc;

  Verification({this.phone, this.kyc});

  Verification.fromJson(Map<String, dynamic> json) {
    phone = json['phone'];
    kyc = json['kyc'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['phone'] = phone;
    data['kyc'] = kyc;
    return data;
  }
}

Map<String, dynamic> _stringKeyedMap(Map<dynamic, dynamic> source) {
  return <String, dynamic>{
    for (final entry in source.entries) entry.key.toString(): entry.value,
  };
}
