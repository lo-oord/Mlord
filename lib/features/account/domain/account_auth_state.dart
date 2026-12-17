import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_profile.dart';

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
  final User? user;
  final AccountProfile? profile;

  /// Increments on every password-recovery auth event.
  final int recoveryTick;

  bool get isSignedIn => status != AccountStatus.guest;
  bool get isAuthenticated => status == AccountStatus.authenticated;
  bool get needsProfile => status == AccountStatus.needsProfile;
  String? get uid => user?.id;
  String? get email => user?.email;

  /// Fallback display name when the profile is not loaded (offline start).
  String get fallbackDisplayName {
    final String? metaName =
        user?.userMetadata?['display_name'] as String? ??
        user?.userMetadata?['full_name'] as String? ??
        user?.userMetadata?['name'] as String?;
    if (metaName != null && metaName.trim().isNotEmpty) return metaName.trim();
    final String mail = user?.email ?? '';
    final int at = mail.indexOf('@');
    return at > 0 ? mail.substring(0, at) : 'Mlord';
  }

  AccountAuthState copyWith({
    AccountStatus? status,
    User? user,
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
