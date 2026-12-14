import '../models/user_model.dart';

/// Stable account identity shared by all authenticated cache keys.
class AccountCacheScope {
  const AccountCacheScope._({
    required this.role,
    required this.account,
    required this.identityType,
  });

  final String role;
  final String account;
  final String identityType;

  String get suffix => '${role}_$account';
  String get profileIdentity => '$identityType:$account';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AccountCacheScope &&
            role == other.role &&
            account == other.account &&
            identityType == other.identityType;
  }

  @override
  int get hashCode => Object.hash(role, account, identityType);

  static AccountCacheScope? fromUser(UserData? user, {required String? role}) {
    final normalizedRole = role?.trim().toLowerCase() ?? '';
    final phone = normalizePhone(user?.phone);
    final email = user?.email?.trim().toLowerCase() ?? '';
    final account = phone.isNotEmpty ? phone : email;
    if ((normalizedRole != 'user' && normalizedRole != 'driver') ||
        account.isEmpty) {
      return null;
    }

    return AccountCacheScope._(
      role: normalizedRole,
      account: account,
      identityType: phone.isNotEmpty ? 'phone' : 'email',
    );
  }

  static String normalizePhone(String? value) {
    return value?.trim().replaceAll(RegExp(r'[\s()-]'), '') ?? '';
  }
}
