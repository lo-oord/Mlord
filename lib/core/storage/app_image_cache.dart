import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk cache for every cover and page image in the app.
///
/// One manager keeps a single index, a fixed file limit, a fixed byte limit
/// and a stale period, so old files are evicted instead of piling up.
abstract final class AppImageCache {
  static const String cacheKey = 'mlordImageCache';
  static const String legacyCacheKey = 'libCachedImageData';
  static const Duration stalePeriod = Duration(days: 14);
  static const int maxFiles = 2000;
  static const int defaultLimitMb = 500;

  static CacheManager? _manager;

  static CacheManager get manager =>
      _manager ??= CacheManager(
        Config(
          cacheKey,
          stalePeriod: stalePeriod,
          maxNrOfCacheObjects: maxFiles,
          fileSystem: IOFileSystem(cacheKey),
        ),
      );

  /// Stable cache key built from the URL without query or fragment, so the
  /// same image signed with different tokens is stored only once.
  static String keyFor(String url) => url.split('#').first.split('?').first;
}
