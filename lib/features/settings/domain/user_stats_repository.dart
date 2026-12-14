abstract interface class UserStatsRepository {
  /// Consecutive days the app was opened, including today after [recordOpen].
  int readStreak();

  /// Marks today as opened and returns the updated streak.
  Future<int> recordOpen(DateTime now);
}
