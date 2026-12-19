import 'account_profile.dart';
import 'account_user.dart';

enum AccountStatus {
  /// No session: the app works fully as a guest.
  guest,

  /// Email sign-up waiting for confirmation.
  unverified,

  /// Signed in (for example with Google) without a profile row yet.
  needsProfile,

  /// Signed in with a complete profile.
  authenticated,
}

class AccountAuthState {
  const AccountAuthState({
    required this.status,
    this.user,
    this.profile,
    this.recoveryTick = 0,
  });

  const AccountAuthState.guest() : this(status: AccountStatus.guest);

  final AccountStatus status;
  final AccountUser? user;
  final AccountProfile? profile;

  /// Increments when a password-recovery link asks for a new password.
  final int recoveryTick;

  bool get isSignedIn => status != AccountStatus.guest;
  bool get isAuthenticated => status == AccountStatus.authenticated;
  bool get needsProfile => status == AccountStatus.needsProfile;
  String? get uid => user?.uid;
  String? get email => user?.email;
  bool get emailVerified => user?.emailVerified ?? false;

  /// Fallback display name when the profile is not loaded (offline start).
  String get fallbackDisplayName {
    final String? metaName = user?.displayName;
    if (metaName != null && metaName.trim().isNotEmpty) return metaName.trim();
    final String mail = user?.email ?? '';
    final int at = mail.indexOf('@');
    return at > 0 ? mail.substring(0, at) : 'Mlord';
  }

  AccountAuthState copyWith({
    AccountStatus? status,
    AccountUser? user,
    AccountProfile? profile,
    int? recoveryTick,
    bool clearProfile = false,
  }) {
    return AccountAuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      profile: clearProfile ? null : profile ?? this.profile,
      recoveryTick: recoveryTick ?? this.recoveryTick,
    );
  }
}
