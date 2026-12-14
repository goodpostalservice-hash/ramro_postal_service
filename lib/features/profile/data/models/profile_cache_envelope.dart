import 'profile_response.dart';

/// Versioned metadata stored with a cached profile.
///
/// Keeping the account scope inside the payload as well as in the Hive key
/// prevents a malformed or stale index from exposing another account's data.
class ProfileCacheEnvelope {
  static const int currentSchemaVersion = 1;

  final ProfileResponse profile;
  final DateTime fetchedAt;
  final int schemaVersion;
  final String userScope;
  final String role;

  const ProfileCacheEnvelope({
    required this.profile,
    required this.fetchedAt,
    required this.userScope,
    required this.role,
    this.schemaVersion = currentSchemaVersion,
  });

  Map<String, dynamic> toJson() => {
    'data': profile.toJson(),
    'fetched_at': fetchedAt.toUtc().millisecondsSinceEpoch,
    'schema_version': schemaVersion,
    'user_scope': userScope,
    'role': role,
  };

  static ProfileCacheEnvelope? tryFromJson(dynamic value) {
    if (value is! Map) return null;

    final json = Map<String, dynamic>.from(value);
    final schemaVersion = _asInt(json['schema_version']);
    final fetchedAtMilliseconds = _asInt(json['fetched_at']);
    final rawProfile = json['data'];
    final userScope = json['user_scope']?.toString().trim() ?? '';
    final role = json['role']?.toString().trim().toLowerCase() ?? '';

    if (schemaVersion != currentSchemaVersion ||
        fetchedAtMilliseconds == null ||
        rawProfile is! Map ||
        userScope.isEmpty ||
        role.isEmpty) {
      return null;
    }

    try {
      return ProfileCacheEnvelope(
        profile: ProfileResponse.fromJson(
          Map<String, dynamic>.from(rawProfile),
        ),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(
          fetchedAtMilliseconds,
          isUtc: true,
        ),
        schemaVersion: currentSchemaVersion,
        userScope: userScope,
        role: role,
      );
    } catch (_) {
      return null;
    }
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
