import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/storage/cache_maintenance.dart';
import '../../../core/storage/preferences_provider.dart';

final Provider<CacheMaintenance> cacheMaintenanceProvider =
    Provider<CacheMaintenance>(
      (Ref ref) => CacheMaintenance(ref.watch(sharedPreferencesProvider)),
    );

/// Real size of every cache layer: images on disk plus saved data caches.
final FutureProvider<int> cacheSizeProvider = FutureProvider<int>((Ref ref) {
  return ref.watch(cacheMaintenanceProvider).totalSizeBytes();
});

final FutureProvider<PackageInfo> packageInfoProvider =
    FutureProvider<PackageInfo>((Ref ref) => PackageInfo.fromPlatform());
