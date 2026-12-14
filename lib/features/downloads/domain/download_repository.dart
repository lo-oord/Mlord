import 'download_task.dart';

abstract interface class DownloadRepository {
  List<DownloadTask> read();

  Future<void> write(List<DownloadTask> tasks);
}
