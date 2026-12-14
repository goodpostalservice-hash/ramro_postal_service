import 'storage_util.dart';

/// Minimal key-value boundary used by feature local data sources.
abstract interface class CacheStore {
  Object? read(String key);

  Future<void> write(String key, Object? value);

  Future<void> remove(String key);
}

/// Hive-backed implementation using the application's already-opened box.
class HiveCacheStore implements CacheStore {
  const HiveCacheStore();

  @override
  Object? read(String key) => SStorageUtil.getData<Object?>(key: key);

  @override
  Future<void> write(String key, Object? value) {
    return SStorageUtil.saveData(key: key, value: value);
  }

  @override
  Future<void> remove(String key) => SStorageUtil.deleteData(key: key);
}
