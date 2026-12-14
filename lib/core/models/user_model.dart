import 'package:hive_flutter/hive_flutter.dart';

part 'user_model.g.dart';

@HiveType(typeId: 1)
class UserData {
  @HiveField(0)
  final String? name;
  @HiveField(1)
  final String? email;
  @HiveField(2)
  final String? phone;

  /// Legacy session role retained only so existing Hive records can migrate.
  /// New code must use `SStorageUtil.getUserRole()` instead.
  @Deprecated('Use SStorageUtil.getUserRole()')
  @HiveField(3)
  final String? userType;
  @HiveField(4)
  final String? image;

  UserData({this.name, this.email, this.phone, this.userType, this.image});

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      name: json['name'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      userType: json['userType'] as String?,
      image: json['image'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'email': email, 'phone': phone, 'image': image};
  }
}
