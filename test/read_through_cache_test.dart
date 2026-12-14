import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/models/data_snapshot.dart';
import 'package:ramro_postal_service/core/storage/read_through_cache.dart';

void main() {
  final now = DateTime(2026, 7, 30, 12);

  test('returns a recent cache without an unnecessary request', () async {
    var remoteCalls = 0;

    final result = await readThroughCache<String>(
      fetchRemote: () async {
        remoteCalls++;
        return 'remote';
      },
      readCache: () async => DataSnapshot.cache(
        'cached',
        fetchedAt: now.subtract(const Duration(minutes: 2)),
      ),
      writeCache: (_) async {},
      freshFor: const Duration(minutes: 5),
      clock: () => now,
    );

    final snapshot = result.getOrElse(
      () => throw StateError('Expected cached data'),
    );
    expect(snapshot.data, 'cached');
    expect(snapshot.isFromCache, isTrue);
    expect(snapshot.isStale, isFalse);
    expect(remoteCalls, 0);
  });

  test('stores and returns a successful remote response', () async {
    String? stored;

    final result = await readThroughCache<String>(
      fetchRemote: () async => 'remote',
      readCache: () async => null,
      writeCache: (value) async => stored = value,
      clock: () => now,
    );

    final snapshot = result.getOrElse(
      () => throw StateError('Expected remote data'),
    );
    expect(snapshot.data, 'remote');
    expect(snapshot.origin, DataOrigin.remote);
    expect(snapshot.fetchedAt, now);
    expect(stored, 'remote');
  });

  test('marks transient cached fallback as stale', () async {
    final cachedAt = now.subtract(const Duration(hours: 2));

    final result = await readThroughCache<String>(
      fetchRemote: () => throw const NoInternetException('offline'),
      readCache: () async => DataSnapshot.cache('cached', fetchedAt: cachedAt),
      writeCache: (_) async {},
      clock: () => now,
    );

    final snapshot = result.getOrElse(
      () => throw StateError('Expected fallback data'),
    );
    expect(snapshot.data, 'cached');
    expect(snapshot.fetchedAt, cachedAt);
    expect(snapshot.isStale, isTrue);
  });

  test('does not hide authorization failure with cached data', () async {
    final result = await readThroughCache<String>(
      fetchRemote: () => throw const UnauthorizedException('expired'),
      readCache: () async => DataSnapshot.cache('cached', fetchedAt: now),
      writeCache: (_) async {},
      clock: () => now,
    );

    expect(
      result.fold<Failure?>((failure) => failure, (_) => null),
      isA<UnauthorizedFailure>(),
    );
  });

  test('ignores a future-dated cache entry', () async {
    final result = await readThroughCache<String>(
      fetchRemote: () => throw const NoInternetException('offline'),
      readCache: () async => DataSnapshot.cache(
        'future',
        fetchedAt: now.add(const Duration(minutes: 1)),
      ),
      writeCache: (_) async {},
      freshFor: const Duration(minutes: 5),
      clock: () => now,
    );

    expect(result.isLeft(), isTrue);
  });

  test('accepts a cache refreshed by another in-flight request', () async {
    var currentTime = now;
    DataSnapshot<String>? cached;

    final result = await readThroughCache<String>(
      fetchRemote: () {
        currentTime = now.add(const Duration(seconds: 2));
        cached = DataSnapshot.cache(
          'refreshed elsewhere',
          fetchedAt: now.add(const Duration(seconds: 1)),
        );
        throw const NoInternetException('offline');
      },
      readCache: () async => cached,
      writeCache: (_) async {},
      clock: () => currentTime,
    );

    final snapshot = result.getOrElse(
      () => throw StateError('Expected the concurrently refreshed cache'),
    );
    expect(snapshot.data, 'refreshed elsewhere');
    expect(snapshot.isStale, isTrue);
  });
}
