/// Versioned metadata stored alongside a JSON-compatible cached payload.
///
/// Feature data sources own their cache keys, schema versions, and expiry
/// policies. This class only defines the common on-disk envelope format.
class CacheEnvelope {
  const CacheEnvelope({
    required this.payload,
    required this.cachedAt,
    required this.schemaVersion,
  });

  static const _payloadKey = 'payload';
  static const _cachedAtKey = 'cached_at';
  static const _schemaVersionKey = 'schema_version';

  final Object? payload;
  final DateTime cachedAt;
  final int schemaVersion;

  bool isExpired(Duration maxAge, {DateTime? now}) {
    final age = (now ?? DateTime.now()).difference(cachedAt);
    return age.isNegative || age > maxAge;
  }

  Map<String, dynamic> toJson() => {
    _payloadKey: payload,
    _cachedAtKey: cachedAt.millisecondsSinceEpoch,
    _schemaVersionKey: schemaVersion,
  };

  factory CacheEnvelope.fromJson(Map<dynamic, dynamic> json) {
    final cachedAtMilliseconds = _asInt(json[_cachedAtKey]);
    final schemaVersion = _asInt(json[_schemaVersionKey]);

    if (cachedAtMilliseconds == null || schemaVersion == null) {
      throw const FormatException('Invalid cache envelope metadata.');
    }

    return CacheEnvelope(
      payload: json[_payloadKey],
      cachedAt: DateTime.fromMillisecondsSinceEpoch(cachedAtMilliseconds),
      schemaVersion: schemaVersion,
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
