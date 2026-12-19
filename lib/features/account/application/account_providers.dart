import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences_provider.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';

/// True only after Firebase initialized with google-services.json.
final Provider<bool> firebaseReadyProvider = Provider<bool>((Ref ref) => false);

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (Ref ref) {
    if (!ref.watch(firebaseReadyProvider)) {
      return const UnavailableAuthRepository();
    }
    return FirebaseAuthRepository(
      FirebaseAuth.instance,
      FirebaseFirestore.instance,
    );
  },
);

/// Single source of truth for the guest mode: only a confirmed, complete
/// account can use the library and sync.
bool libraryAllowedForStatus(AccountStatus status) =>
    status == AccountStatus.authenticated;

final Provider<AccountStatus> accountStatusProvider = Provider<AccountStatus>(
  (Ref ref) => ref.watch(
    accountProvider.select(
      (AccountAuthState state) => state.status,
    ),
  ),
);

final Provider<bool> canUseLibraryProvider = Provider<bool>(
  (Ref ref) => libraryAllowedForStatus(ref.watch(accountStatusProvider)),
);

final Provider<bool> isGuestProvider = Provider<bool>(
  (Ref ref) => ref.watch(accountStatusProvider) == AccountStatus.guest,
);

class AccountController extends Notifier<AccountAuthState> {
  StreamSubscription<AuthSignal>? _subscription;
  int _generation = 0;
  bool _disposed = false;

  @override
  AccountAuthState build() {
    final AuthRepository repository = ref.watch(authRepositoryProvider);
    _disposed = false;
    _subscription = repository.signals.listen(
      (AuthSignal signal) {
        if (signal.passwordRecovery) {
          state = state.copyWith(recoveryTick: state.recoveryTick + 1);
        }
        unawaited(refresh());
      },
      onError: (Object _) {
        // A network error while refreshing the token keeps the user signed in.
      },
    );
    ref.onDispose(() {
      _disposed = true;
      unawaited(_subscription?.cancel());
    });
    unawaited(refresh());
    return const AccountAuthState.guest();
  }

  Future<void> refresh() async {
    final int generation = ++_generation;
    try {
      if (ref.read(firebaseReadyProvider)) {
        try {
          await FirebaseAuth.instance.currentUser?.reload();
        } on Object {
          // Offline: use the cached user state.
        }
      }
      final AccountAuthState next = await ref
          .read(authRepositoryProvider)
          .refresh();
      if (_disposed || generation != _generation) return;
      state = next.copyWith(recoveryTick: state.recoveryTick);
    } on Object {
      // Keep the last known state when the device is offline.
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .signUp(
          email: email,
          password: password,
          username: username,
          displayName: displayName,
          birthDate: birthDate,
          country: country,
          gender: gender,
          termsAccepted: termsAccepted,
        );
    await refresh();
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .signInWithPassword(email: email, password: password);
    await refresh();
  }

  Future<void> signInWithGoogle() async {
    await ref.read(authRepositoryProvider).signInWithGoogle();
    await refresh();
  }

  Future<void> resendConfirmation(String email) async {
    await ref.read(authRepositoryProvider).resendConfirmation(email);
  }

  Future<void> resetPassword(String email) async {
    await ref.read(authRepositoryProvider).resetPassword(email);
  }

  Future<void> updatePassword(String password) async {
    await ref.read(authRepositoryProvider).updatePassword(password);
  }

  Future<void> reauthenticateWithPassword(String password) async {
    await ref.read(authRepositoryProvider).reauthenticateWithPassword(password);
  }

  Future<void> createProfile({
    required String username,
    required String displayName,
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .createProfile(
          username: username,
          displayName: displayName,
          birthDate: birthDate,
          country: country,
          gender: gender,
          termsAccepted: termsAccepted,
        );
    await refresh();
  }

  Future<void> changeUsername(String username) async {
    final AccountProfile profile = await ref
        .read(authRepositoryProvider)
        .changeUsername(username);
    if (_disposed) return;
    state = state.copyWith(profile: profile);
  }

  Future<void> updateProfile({
    String? displayName,
    String? bio,
    DateTime? birthDate,
    String? country,
    String? gender,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final AccountProfile profile = await ref
        .read(authRepositoryProvider)
        .updateProfile(
          displayName: displayName,
          bio: bio,
          birthDate: birthDate,
          country: country,
          gender: gender,
          avatarUrl: avatarUrl,
          clearAvatar: clearAvatar,
        );
    if (_disposed) return;
    state = state.copyWith(profile: profile);
  }

  Future<String> uploadAvatar(Uint8List bytes, String contentType) async {
    final String? uid = state.uid;
    if (uid == null) throw const AuthFailure('not_authenticated');
    final String path = await ref
        .read(authRepositoryProvider)
        .uploadAvatar(uid: uid, bytes: bytes, contentType: contentType);
    // Refresh the cached profile so the new image shows immediately.
    await refresh();
    return path;
  }

  Future<void> removeAvatarObject(String path) async {
    await ref.read(authRepositoryProvider).removeAvatarObject(path);
  }

  Future<void> changeEmail(String email, {String? currentPassword}) async {
    await ref
        .read(authRepositoryProvider)
        .changeEmail(email, currentPassword: currentPassword);
    await refresh();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
    await refresh();
  }

  Future<void> linkGoogle() async {
    await ref.read(authRepositoryProvider).linkGoogle();
    await refresh();
  }

  Future<void> unlinkGoogle() async {
    await ref.read(authRepositoryProvider).unlinkGoogle();
    await refresh();
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    if (_disposed) return;
    state = const AccountAuthState.guest();
  }

  Future<void> deleteAccount() async {
    final String? uid = state.uid;
    await ref.read(authRepositoryProvider).deleteAccount();
    if (uid != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.remove('account.onboarded.$uid');
    }
    if (_disposed) return;
    state = const AccountAuthState.guest();
  }

  bool isOnboarded(String uid) {
    return ref.read(sharedPreferencesProvider).getBool('account.onboarded.$uid') ??
        false;
  }

  Future<void> markOnboarded(String uid) async {
    await ref
        .read(sharedPreferencesProvider)
        .setBool('account.onboarded.$uid', true);
  }

  void clearRecovery() {
    if (state.recoveryTick == 0) return;
    state = state.copyWith(recoveryTick: 0);
  }
}

/// True when the user signed in but has not seen the optional first-time step.
bool needsOnboarding(WidgetRef ref) {
  final AccountAuthState account = ref.read(accountProvider);
  final String? uid = account.uid;
  if (account.status != AccountStatus.authenticated || uid == null) {
    return false;
  }
  return !ref.read(accountProvider.notifier).isOnboarded(uid);
}

final NotifierProvider<AccountController, AccountAuthState> accountProvider =
    NotifierProvider<AccountController, AccountAuthState>(AccountController.new);
