/// A token bucket per key (a client address), in memory.
///
/// Each key holds up to [perMinute] tokens and gets them back at
/// [perMinute] per minute. The map is bounded by [maxKeys]: idle keys go
/// first, and if every key is busy the whole map is cleared (a reset of
/// the limits rather than unbounded memory).
final class RateLimiter {
  /// A limiter of [perMinute] per key; 0 lets everything through.
  RateLimiter(this.perMinute, {this.maxKeys = 50000, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Tokens per minute and key.
  final int perMinute;

  /// The most keys kept.
  final int maxKeys;

  final DateTime Function() _now;
  final Map<String, _Bucket> _buckets = {};

  /// Whether [key] still has a token, without using it.
  bool allows(String key) {
    if (perMinute <= 0) return true;
    return _bucket(key).tokens >= 1;
  }

  /// Uses a token of [key]; `false` when there is none left.
  bool take(String key) {
    if (perMinute <= 0) return true;
    final bucket = _bucket(key);
    if (bucket.tokens < 1) return false;
    bucket.tokens -= 1;
    return true;
  }

  /// Seconds until [key] has a token again (at least 1).
  int retryAfter(String key) {
    if (perMinute <= 0) return 1;
    final missing = 1 - _bucket(key).tokens;
    final seconds = (missing * 60 / perMinute).ceil();
    return seconds < 1 ? 1 : seconds;
  }

  _Bucket _bucket(String key) {
    final now = _now();
    final bucket = _buckets[key];
    if (bucket == null) {
      if (_buckets.length >= maxKeys) _evict(now);
      return _buckets[key] = _Bucket(perMinute.toDouble(), now);
    }
    final elapsed = now.difference(bucket.updated).inMicroseconds / 60e6;
    if (elapsed > 0) {
      bucket
        ..tokens = (bucket.tokens + elapsed * perMinute).clamp(
          0,
          perMinute.toDouble(),
        )
        ..updated = now;
    }
    return bucket;
  }

  void _evict(DateTime now) {
    _buckets.removeWhere(
      (_, bucket) =>
          now.difference(bucket.updated) > const Duration(minutes: 1),
    );
    if (_buckets.length >= maxKeys) _buckets.clear();
  }
}

final class _Bucket {
  _Bucket(this.tokens, this.updated);

  double tokens;
  DateTime updated;
}
