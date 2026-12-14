enum DataOrigin { remote, cache }

/// A value together with enough metadata for the UI to represent it honestly.
class DataSnapshot<T> {
  const DataSnapshot({
    required this.data,
    required this.origin,
    required this.fetchedAt,
    this.isStale = false,
  });

  factory DataSnapshot.remote(T data, {DateTime? fetchedAt}) => DataSnapshot(
    data: data,
    origin: DataOrigin.remote,
    fetchedAt: fetchedAt ?? DateTime.now(),
  );

  factory DataSnapshot.cache(T data, {required DateTime fetchedAt}) =>
      DataSnapshot(data: data, origin: DataOrigin.cache, fetchedAt: fetchedAt);

  final T data;
  final DataOrigin origin;
  final DateTime fetchedAt;
  final bool isStale;

  bool get isFromCache => origin == DataOrigin.cache;

  DataSnapshot<T> asStale() => DataSnapshot(
    data: data,
    origin: DataOrigin.cache,
    fetchedAt: fetchedAt,
    isStale: true,
  );
}
