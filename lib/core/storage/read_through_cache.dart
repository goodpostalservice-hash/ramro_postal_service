import 'package:dartz/dartz.dart';

import '../error/failure_mapper.dart';
import '../error/failures.dart';
import '../models/data_snapshot.dart';

typedef CacheFallbackPolicy = bool Function(Failure failure);

/// Reads a recent cache immediately when requested, otherwise refreshes it.
/// A transient refresh failure can return the last usable value as stale data.
Future<Either<Failure, DataSnapshot<T>>> readThroughCache<T>({
  required Future<T> Function() fetchRemote,
  required Future<DataSnapshot<T>?> Function() readCache,
  required Future<void> Function(T data) writeCache,
  Duration? freshFor,
  CacheFallbackPolicy canFallback = FailureMapper.isTransient,
  DateTime Function() clock = DateTime.now,
}) async {
  DataSnapshot<T>? cached;
  final now = clock();

  if (freshFor != null) {
    cached = await _readCacheSafely(readCache, now);
    if (cached != null && _isFresh(cached.fetchedAt, now, freshFor)) {
      return Right(cached);
    }
  }

  late final T remote;
  try {
    remote = await fetchRemote();
  } catch (error) {
    final failure = FailureMapper.from(error);
    if (!canFallback(failure)) return Left(failure);

    // Another in-flight request may have refreshed the cache while this one
    // was waiting. Compare that value with the current time, not this
    // request's start time.
    cached ??= await _readCacheSafely(readCache, clock());
    return cached == null ? Left(failure) : Right(cached.asStale());
  }

  try {
    await writeCache(remote);
  } catch (_) {
    // A cache write must never turn valid remote data into a failed request.
  }
  return Right(DataSnapshot.remote(remote, fetchedAt: clock()));
}

Future<DataSnapshot<T>?> _readCacheSafely<T>(
  Future<DataSnapshot<T>?> Function() readCache,
  DateTime now,
) async {
  try {
    final cached = await readCache();
    if (cached == null || cached.fetchedAt.isAfter(now)) return null;
    return cached;
  } catch (_) {
    return null;
  }
}

bool _isFresh(DateTime fetchedAt, DateTime now, Duration freshFor) {
  final age = now.difference(fetchedAt);
  return !age.isNegative && age <= freshFor;
}
