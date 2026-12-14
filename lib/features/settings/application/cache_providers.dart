import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../domain/image_cache_service.dart';

final Provider<ImageCacheService> imageCacheServiceProvider =
    Provider<ImageCacheService>((Ref ref) => const FileImageCacheService());

final FutureProvider<int> cacheSizeProvider = FutureProvider<int>((Ref ref) {
  return ref.watch(imageCacheServiceProvider).sizeBytes();
});

final FutureProvider<PackageInfo> packageInfoProvider =
    FutureProvider<PackageInfo>((Ref ref) => PackageInfo.fromPlatform());
