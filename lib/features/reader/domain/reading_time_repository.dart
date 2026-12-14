abstract interface class ReadingTimeRepository {
  int readSeconds();

  Future<void> writeSeconds(int seconds);
}
