import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Reads and clears the folder cached_network_image uses for covers.
abstract interface class ImageCacheService {
  Future<int> sizeBytes();

  Future<void> clear();
}

class FileImageCacheService implements ImageCacheService {
  const FileImageCacheService();

  static const String _folderName = 'libCachedImageData';

  Future<Directory> _cacheDir() async {
    final Directory temp = await getTemporaryDirectory();
    return Directory('${temp.path}/$_folderName');
  }

  @override
  Future<int> sizeBytes() async {
    final Directory dir = await _cacheDir();
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final FileSystemEntity entity in dir.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  @override
  Future<void> clear() async {
    final Directory dir = await _cacheDir();
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
  }
}
