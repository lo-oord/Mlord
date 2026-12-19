import 'dart:typed_data';

import 'account_auth_state.dart';
import 'account_profile.dart';

/// Error with a stable code that the UI translates.
class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final String code;

  @override
  String toString() => 'AuthFailure($code)';
}

/// Notification that the auth session changed.
class AuthSignal {
  const AuthSignal({this.passwordRecovery = false});

  final bool passwordRecovery;
}

/// Contract for every auth and account action. The UI and sync code depend
/// only on this interface, never on backend types.
abstract interface class AuthRepository {
  Stream<AuthSignal> get signals;

  /// Reads the current session and profile. Throws [AuthFailure] on network
  /// errors only when there is no usable state.
  Future<AccountAuthState> refresh();

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  });

  Future<void> signInWithPassword({
    required String email,
    required String password,
  });

  Future<void> signInWithGoogle();

  Future<void> resendConfirmation(String email);

  Future<void> resetPassword(String email);

  Future<void> updatePassword(String password);

  Future<void> signOut();

  /// Re-enters the current password for sensitive actions.
  Future<void> reauthenticateWithPassword(String password);

  Future<void> deleteAccount();

  Future<bool> isUsernameAvailable(String username);

  Future<AccountProfile> createProfile({
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  });

  Future<AccountProfile> changeUsername(String username);

  Future<AccountProfile> updateProfile({
    String? displayName,
    String? bio,
    DateTime? birthDate,
    String? country,
    String? gender,
    String? avatarUrl,
    bool clearAvatar = false,
  });

  Future<String> uploadAvatar({
    required String uid,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> removeAvatarObject(String path);

  /// Sends the change-email link. When [currentPassword] is given, the user
  /// is re-authenticated first.
  Future<void> changeEmail(String newEmail, {String? currentPassword});

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> linkGoogle();

  Future<void> unlinkGoogle();
}

/// Used when Firebase initialization failed.
/// The app keeps working as a guest and every action shows a clear message.
class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  @override
  Stream<AuthSignal> get signals => const Stream<AuthSignal>.empty();

  @override
  Future<AccountAuthState> refresh() async => const AccountAuthState.guest();

  Never _fail() => throw const AuthFailure('unavailable');

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async => _fail();

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async => _fail();

  @override
  Future<void> signInWithGoogle() async => _fail();

  @override
  Future<void> resendConfirmation(String email) async => _fail();

  @override
  Future<void> resetPassword(String email) async => _fail();

  @override
  Future<void> updatePassword(String password) async => _fail();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> reauthenticateWithPassword(String password) async => _fail();

  @override
  Future<void> deleteAccount() async => _fail();

  @override
  Future<bool> isUsernameAvailable(String username) async => _fail();

  @override
  Future<AccountProfile> createProfile({
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async => _fail();

  @override
  Future<AccountProfile> changeUsername(String username) async => _fail();

  @override
  Future<AccountProfile> updateProfile({
    String? displayName,
    String? bio,
    DateTime? birthDate,
    String? country,
    String? gender,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async => _fail();

  @override
  Future<String> uploadAvatar({
    required String uid,
    required Uint8List bytes,
    required String contentType,
  }) async => _fail();

  @override
  Future<void> removeAvatarObject(String path) async => _fail();

  @override
  Future<void> changeEmail(String newEmail, {String? currentPassword}) async =>
      _fail();

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => _fail();

  @override
  Future<void> linkGoogle() async => _fail();

  @override
  Future<void> unlinkGoogle() async => _fail();
}
