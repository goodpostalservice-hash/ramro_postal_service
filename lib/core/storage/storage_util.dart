import 'package:hive_flutter/adapters.dart';

import '../constants/app_strings.dart';
import '../constants/const_keys.dart';
import '../models/user_model.dart';
import 'account_cache_scope.dart';

class SStorageUtil {
  static Future<void> initStorage() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(UserDataAdapter());
    }
    await Hive.openBox(SAppStrings.application);
    await migrateLegacyUserRole();
  }

  static Future<void> saveData({required String key, dynamic value}) async {
    await Hive.box(SAppStrings.application).put(key, value);
  }

  static T? getData<T>({required String key}) {
    return Hive.box(SAppStrings.application).get(key);
  }

  static Future<void> deleteData({required String key}) async {
    await Hive.box(SAppStrings.application).delete(key);
  }

  static Future<void> deleteAll() async {
    await Hive.box(SAppStrings.application).clear();
  }

  static Future<void> saveUserData({required UserData userData}) async {
    await saveData(key: SConstKeys.userData, value: userData);
  }

  static UserData? getUserData() {
    final data = getData<dynamic>(key: SConstKeys.userData);

    if (data == null) return null;
    if (data is UserData) {
      return data;
    }
    if (data is Map) {
      return UserData.fromJson(Map<String, dynamic>.from(data));
    }

    return null;
  }

  static Future<void> deleteUserData() async {
    await deleteData(key: SConstKeys.userData);
  }

  static String? _normalizeUserRole(Object? value) {
    final role = value?.toString().trim().toLowerCase();
    return role == 'user' || role == 'driver' ? role : null;
  }

  static Future<void> saveUserRole(String role) async {
    final normalizedRole = _normalizeUserRole(role);
    if (normalizedRole == null) {
      throw ArgumentError.value(role, 'role', 'Expected user or driver');
    }
    await saveData(key: SConstKeys.userRole, value: normalizedRole);
  }

  static String? getUserRole() {
    final storedRole = _normalizeUserRole(
      getData<dynamic>(key: SConstKeys.userRole),
    );
    if (storedRole != null) return storedRole;
    return _normalizeUserRole(getUserData()?.userType);
  }

  /// Copies the old profile-embedded role to its dedicated key. This is safe
  /// to call more than once, and a valid dedicated value always wins.
  static Future<void> migrateLegacyUserRole() async {
    final storedRole = _normalizeUserRole(
      getData<dynamic>(key: SConstKeys.userRole),
    );
    if (storedRole != null) {
      await saveUserRole(storedRole);
      return;
    }

    // ignore: deprecated_member_use_from_same_package
    final legacyRole = _normalizeUserRole(getUserData()?.userType);
    if (legacyRole != null) await saveUserRole(legacyRole);
  }

  static Future<void> deleteUserRole() async {
    await deleteData(key: SConstKeys.userRole);
  }

  /// Removes cached data that belongs to the currently authenticated account.
  /// Public reference caches (packages, terms, privacy) intentionally remain.
  static Future<void> clearCurrentUserCaches() async {
    final scope = AccountCacheScope.fromUser(
      getUserData(),
      role: getUserRole(),
    );
    if (scope == null) return;

    final profileKey =
        '${SConstKeys.profileCachePrefix}${Uri.encodeComponent('${scope.role}|${scope.profileIdentity}')}';
    final box = Hive.box(SAppStrings.application);
    final keys = box.keys.where((key) {
      final value = key.toString();
      return value == profileKey ||
          ((value.startsWith('saved_addresses_v') ||
                  value.startsWith('my_qr_v') ||
                  value.startsWith('order_history_v') ||
                  value.startsWith('order_details_v') ||
                  value.startsWith('earning_') ||
                  value.startsWith('wallet_v')) &&
              (value.endsWith('_${scope.suffix}') ||
                  value.contains('_${scope.suffix}_')));
    }).toList();
    if (keys.isNotEmpty) await box.deleteAll(keys);
  }

  // ─── House Marker Cache Methods ───────────────────────────────────────────
  static const String _houseCachePrefix = 'house_cache_';
  static const Duration _cacheExpiry = Duration(minutes: 30);

  static DateTime? getHouseCacheSavedAt({required String cacheKey}) {
    final data = getData<dynamic>(key: '$_houseCachePrefix$cacheKey');
    if (data is! Map) return null;
    final timestamp = int.tryParse(data['at']?.toString() ?? '');
    return timestamp == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  /// Save house data to cache
  static Future<void> saveHouseCache({
    required String cacheKey,
    required List<Map<String, dynamic>> houses,
  }) async {
    // Bound disk usage as users browse many neighbourhoods. Oversized results
    // can still be displayed from memory without persisting a partial subset.
    if (houses.length > 20000) return;
    final key = '$_houseCachePrefix$cacheKey';
    final now = DateTime.now().millisecondsSinceEpoch;

    await saveData(key: key, value: {'at': now, 'houses': houses});
    final box = Hive.box(SAppStrings.application);
    final entries = <({String key, int at, int count})>[];
    for (final rawKey in box.keys.toList()) {
      if (rawKey is! String || !rawKey.startsWith(_houseCachePrefix)) continue;
      final value = box.get(rawKey);
      if (value is Map && value['houses'] is List) {
        entries.add((
          key: rawKey,
          at: int.tryParse(value['at']?.toString() ?? '') ?? 0,
          count: (value['houses'] as List).length,
        ));
      }
    }
    entries.sort((a, b) => a.at.compareTo(b.at));
    var recordCount = entries.fold<int>(0, (sum, entry) => sum + entry.count);
    var areaCount = entries.length;
    final evicted = <String>[];
    for (final entry in entries) {
      if (areaCount <= 64 && recordCount <= 50000) break;
      evicted.add(entry.key);
      areaCount--;
      recordCount -= entry.count;
    }
    if (evicted.isNotEmpty) await box.deleteAll(evicted);
  }

  /// Get house data from cache
  static List<Map<String, dynamic>>? getHouseCache({required String cacheKey}) {
    final key = '$_houseCachePrefix$cacheKey';
    final data = getData<dynamic>(key: key);

    if (data == null) return null;

    final now = DateTime.now().millisecondsSinceEpoch;
    final expiryMs = _cacheExpiry.inMilliseconds;

    // Current format keeps one timestamp for the entire grid and can preserve
    // a valid empty response. This prevents repeatedly requesting empty areas.
    if (data is Map) {
      final cachedAt = int.tryParse(data['at']?.toString() ?? '') ?? 0;
      final age = now - cachedAt;
      if (age < 0 || age > expiryMs || data['houses'] is! List) return null;
      return (data['houses'] as List)
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
    }

    // Read the legacy per-item timestamp format until old entries expire.
    if (data is! List) return null;
    final validHouses = <Map<String, dynamic>>[];
    for (final item in data) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final cachedAt = map['at'] as int? ?? 0;

        final age = now - cachedAt;
        if (age >= 0 && age <= expiryMs) {
          validHouses.add(map);
        }
      }
    }

    return validHouses.isEmpty ? null : validHouses;
  }

  /// Clear all house marker cache entries
  static Future<void> clearHouseCache() async {
    final box = Hive.box(SAppStrings.application);
    final keysToDelete = <String>[];

    for (final key in box.keys) {
      if (key.toString().startsWith(_houseCachePrefix)) {
        keysToDelete.add(key.toString());
      }
    }

    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }

  /// Clean expired cache entries (call periodically)
  static Future<void> cleanExpiredHouseCache() async {
    final box = Hive.box(SAppStrings.application);
    final now = DateTime.now().millisecondsSinceEpoch;
    final expiryMs = _cacheExpiry.inMilliseconds;
    final keysToDelete = <String>[];

    for (final key in box.keys) {
      final keyStr = key.toString();
      if (!keyStr.startsWith(_houseCachePrefix)) continue;

      final data = box.get(key);
      if (data is Map) {
        final cachedAt = int.tryParse(data['at']?.toString() ?? '') ?? 0;
        final age = now - cachedAt;
        if (age < 0 || age > expiryMs) keysToDelete.add(keyStr);
        continue;
      }
      if (data is! List) {
        keysToDelete.add(keyStr);
        continue;
      }

      bool allExpired = true;
      for (final item in data) {
        if (item is Map) {
          final cachedAt = item['at'] as int? ?? 0;
          final age = now - cachedAt;
          if (age >= 0 && age <= expiryMs) {
            allExpired = false;
            break;
          }
        }
      }

      if (allExpired) {
        keysToDelete.add(keyStr);
      }
    }

    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }
}
