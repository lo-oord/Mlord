import 'dart:io';

import 'package:disk_space_plus/disk_space_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Reads real storage numbers for the downloads screen.
abstract interface class DownloadStorageService {
  Future<int> downloadsBytes();

  Future<int> freeBytes();
}

class DeviceDownloadStorageService implements DownloadStorageService {
  const DeviceDownloadStorageService();

  static const String _folderName = 'downloads';

  @override
  Future<int> downloadsBytes() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${documents.path}/$_folderName');
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final FileSystemEntity entity in dir.list(recursive: true)) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  @override
  Future<int> freeBytes() async {
    try {
      final double? free = await DiskSpacePlus().getFreeDiskSpace;
      return free?.round() ?? 0;
    } on Object {
      return 0;
    }
  }
}
