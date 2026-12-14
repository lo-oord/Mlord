import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';

/// Fixed local profile, replaced by a real account repository later.
class LocalUserProfileRepository implements UserProfileRepository {
  const LocalUserProfileRepository();

  @override
  UserProfile read() {
    return const UserProfile(displayName: 'Lord', username: '@lord');
  }
}
