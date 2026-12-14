class UserWallet {
  bool? success;
  Wallet? wallet;

  UserWallet({this.success, this.wallet});

  UserWallet.fromJson(Map<String, dynamic> json) {
    final rawSuccess = json['success'];
    success = rawSuccess is bool
        ? rawSuccess
        : rawSuccess == 1 || rawSuccess?.toString().toLowerCase() == 'true';
    final rawWallet = json['wallet'];
    wallet = rawWallet is Map
        ? Wallet.fromJson(Map<String, dynamic>.from(rawWallet))
        : null;
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'wallet': wallet?.toJson(),
  };
}

class Wallet {
  int? id;
  int? userId;
  String? userType;
  int? avilableTokens;
  int? usedTokens;
  String? createdAt;
  String? updatedAt;

  Wallet({
    this.id,
    this.userId,
    this.userType,
    this.avilableTokens,
    this.usedTokens,
    this.createdAt,
    this.updatedAt,
  });

  Wallet.fromJson(Map<String, dynamic> json) {
    id = _asInt(json['id']);
    userId = _asInt(json['user_id']);
    userType = json['user_type']?.toString();
    avilableTokens = _asInt(json['avilable_tokens']);
    usedTokens = _asInt(json['used_tokens']);
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'user_type': userType,
    'avilable_tokens': avilableTokens,
    'used_tokens': usedTokens,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value?.toString() ?? '');
}
