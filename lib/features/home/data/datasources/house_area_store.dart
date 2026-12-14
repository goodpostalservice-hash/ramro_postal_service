import '../../../../core/storage/storage_util.dart';
import '../models/map_data_response.dart';

class StoredHouseArea {
  const StoredHouseArea(this.houses, this.savedAt);
  final List<AddressData> houses;
  final DateTime savedAt;
}

abstract class HouseAreaStore {
  StoredHouseArea? read(String key);
  Future<void> write(String key, StoredHouseArea area);
  Future<void> clear();
}

class HiveHouseAreaStore implements HouseAreaStore {
  @override
  StoredHouseArea? read(String key) {
    try {
      final rows = SStorageUtil.getHouseCache(cacheKey: key);
      final savedAt = SStorageUtil.getHouseCacheSavedAt(cacheKey: key);
      if (rows == null || savedAt == null) return null;
      return StoredHouseArea(rows.map(AddressData.fromJson).toList(), savedAt);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, StoredHouseArea area) async {
    try {
      await SStorageUtil.saveHouseCache(
        cacheKey: key,
        houses: area.houses.map((h) => h.toJson()).toList(),
      );
      await SStorageUtil.cleanExpiredHouseCache();
    } catch (_) {
      // Persistence must not interrupt a valid in-memory map layer.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await SStorageUtil.clearHouseCache();
    } catch (_) {
      // Also works before storage is opened or after logout.
    }
  }
}
