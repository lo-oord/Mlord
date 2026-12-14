import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../library/application/reading_providers.dart';
import '../../reader/application/reading_time_providers.dart';
import '../data/local_user_profile_repository.dart';
import '../data/shared_prefs_user_stats_repository.dart';
import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';
import '../domain/user_stats_repository.dart';

final Provider<UserProfileRepository> userProfileRepositoryProvider =
    Provider<UserProfileRepository>(
      (Ref ref) => const LocalUserProfileRepository(),
    );

final Provider<UserProfile> userProfileProvider = Provider<UserProfile>((
  Ref ref,
) {
  return ref.watch(userProfileRepositoryProvider).read();
});

final Provider<UserStatsRepository> userStatsRepositoryProvider =
    Provider<UserStatsRepository>(
      (Ref ref) =>
          SharedPrefsUserStatsRepository(ref.watch(sharedPreferencesProvider)),
    );

final Provider<int> streakDaysProvider = Provider<int>((Ref ref) {
  return ref.watch(userStatsRepositoryProvider).readStreak();
});

/// Total chapters marked as read in the whole library.
final Provider<int> chaptersReadProvider = Provider<int>((Ref ref) {
  final Map<String, Set<double>> progress = ref.watch(readChaptersProvider);
  return progress.values.fold<int>(
    0,
    (int sum, Set<double> chapters) => sum + chapters.length,
  );
});

/// Minutes the user spent inside the reader.
final Provider<int> readingMinutesProvider = Provider<int>((Ref ref) {
  return ref.watch(readingTimeProvider) ~/ 60;
});
