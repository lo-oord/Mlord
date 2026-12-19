import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/firebase/firebase_config.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/account_user.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AccountProfile? _cachedProfile;
  bool _googleInitialized = false;

  static const List<String> _syncCollections = <String>[
    'library_entries',
    'reading_progress',
    'bookmarks',
    'reading_history',
    'reading_stats_daily',
    'user_settings',
  ];

  @override
  Stream<AuthSignal> get signals => _auth.authStateChanges().map<AuthSignal>(
    (User? _) => const AuthSignal(),
  );

  @override
  Future<AccountAuthState> refresh() => _resolve(_auth.currentUser);

  AccountUser _accountUser(User user) {
    final Set<String> providers = <String>{
      for (final UserInfo info in user.providerData) info.providerId,
    };
    if (user.email != null && user.email!.isNotEmpty && providers.isEmpty) {
      providers.add('password');
    }
    return AccountUser(
      uid: user.uid,
      email: user.email,
      emailVerified: user.emailVerified,
      providerIds: providers,
      displayName: user.displayName,
    );
  }

  Future<AccountAuthState> _resolve(User? user) async {
    if (user == null) {
      _cachedProfile = null;
      return const AccountAuthState.guest();
    }
    final AccountUser accountUser = _accountUser(user);
    if (!user.emailVerified && accountUser.hasPasswordProvider) {
      return AccountAuthState(
        status: AccountStatus.unverified,
        user: accountUser,
      );
    }

    AccountProfile? profile = _cachedProfile?.id == user.uid
        ? _cachedProfile
        : null;
    bool fetched = false;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _db
          .collection('profiles')
          .doc(user.uid)
          .get();
      final Map<String, dynamic>? data = doc.data();
      profile = data == null
          ? null
          : AccountProfile.fromMap(<String, dynamic>{
              ...data,
              'id': user.uid,
            });
      _cachedProfile = profile;
      fetched = true;
    } on Object {
      // Offline or temporary error: keep the cached profile or stay signed in.
    }

    if (profile == null) {
      if (!fetched) {
        return AccountAuthState(
          status: AccountStatus.authenticated,
          user: accountUser,
        );
      }
      return AccountAuthState(
        status: AccountStatus.needsProfile,
        user: accountUser,
      );
    }
    return AccountAuthState(
      status: AccountStatus.authenticated,
      user: accountUser,
      profile: profile,
    );
  }

  Future<void> _ensureGoogle() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: FirebaseConfig.googleWebClientId,
    );
    _googleInitialized = true;
  }

  Future<String> _googleIdToken() async {
    try {
      await _ensureGoogle();
      final GoogleSignInAccount account = await GoogleSignIn.instance
          .authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFailure('google_config');
      }
      return idToken;
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (error) {
      final String code = error.code.name.toLowerCase();
      if (code.contains('cancel') || code.contains('interrupt')) {
        throw const AuthFailure('cancelled');
      }
      if (code.contains('config')) {
        throw const AuthFailure('google_config');
      }
      throw const AuthFailure('google_unavailable');
    } on PlatformException catch (error) {
      throw _googlePlatformFailure(error);
    } on Object {
      throw const AuthFailure('google_unavailable');
    }
  }

  AuthFailure _googlePlatformFailure(PlatformException error) {
    final String text = '${error.code} ${error.message ?? ''}'.toLowerCase();
    if (text.contains('cancel') ||
        text.contains('interrupted') ||
        text.contains('12501')) {
      return const AuthFailure('cancelled');
    }
    if (text.contains('developer_error') ||
        text.contains('12500') ||
        text.contains('api_exception: 10') ||
        RegExp(r'\b10\b').hasMatch(text)) {
      return const AuthFailure('google_config');
    }
    if (text.contains('network') ||
        text.contains('12502') ||
        text.contains('timeout')) {
      return const AuthFailure('network');
    }
    return const AuthFailure('google_unavailable');
  }

  Future<void> _googleSignOutQuietly() async {
    if (!_googleInitialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } on Object {
      // Nothing to clear.
    }
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      final User? user = credential.user;
      if (user == null) throw const AuthFailure('unknown');
      try {
        await user.updateDisplayName(displayName);
      } on Object {
        // The name is saved again when the profile is created.
      }
      try {
        await createProfile(
          username: username,
          displayName: displayName,
          ageConfirmed: true,
          termsAccepted: true,
        );
      } on Object {
        try {
          await user.delete();
        } on Object {
          // Best effort rollback of the new auth account.
        }
        rethrow;
      }
      try {
        await user.sendEmailVerification();
      } on Object {
        // The verify screen can resend the link.
      }
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      final AuthFailure failure = _mapAuthError(error);
      // Never reveal whether an email is already registered.
      if (failure.code == 'email_taken') return;
      throw failure;
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      if (FirebaseConfig.googleNativeEnabled) {
        final String idToken = await _googleIdToken();
        await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
      } else {
        await _auth.signInWithProvider(GoogleAuthProvider());
      }
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    try {
      await user.sendEmailVerification();
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on Object catch (error) {
      final AuthFailure failure = _mapGenericError(error);
      // Keep the response generic and do not reveal account existence.
      if (failure.code == 'rate_limited' || failure.code == 'network') {
        throw failure;
      }
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    try {
      await user.updatePassword(password);
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignOutQuietly();
    try {
      await _auth.signOut();
    } on Object {
      // The session is already gone.
    }
    _cachedProfile = null;
  }

  @override
  Future<void> deleteAccount() async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    try {
      await _deleteUserData(user.uid);
      await user.delete();
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
    _cachedProfile = null;
  }

  Future<void> _deleteUserData(String uid) async {
    String? username;
    try {
      final DocumentSnapshot<Map<String, dynamic>> profileDoc = await _db
          .collection('profiles')
          .doc(uid)
          .get();
      username = profileDoc.data()?['username'] as String?;
    } on Object {
      // Continue with the rest of the cleanup.
    }

    final List<DocumentReference<Map<String, dynamic>>> refs =
        <DocumentReference<Map<String, dynamic>>>[];
    if (username != null && username.isNotEmpty) {
      refs.add(_db.collection('usernames').doc(username));
    }
    refs.add(_db.collection('profiles').doc(uid));
    refs.add(_db.collection('users').doc(uid));
    for (final String collection in _syncCollections) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('users')
            .doc(uid)
            .collection(collection)
            .get();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snap.docs) {
          refs.add(doc.reference);
        }
      } on Object {
        // Best effort for each collection.
      }
    }
    for (int i = 0; i < refs.length; i += 400) {
      final WriteBatch batch = _db.batch();
      for (final DocumentReference<Map<String, dynamic>> ref
          in refs.skip(i).take(400)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    final String name = username.trim().toLowerCase();
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _db
          .collection('usernames')
          .doc(name)
          .get();
      return !doc.exists;
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<AccountProfile> createProfile({
    required String username,
    required String displayName,
    required bool ageConfirmed,
    required bool termsAccepted,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final String name = username.trim().toLowerCase();
    final DocumentReference<Map<String, dynamic>> usernameRef = _db
        .collection('usernames')
        .doc(name);
    final DocumentReference<Map<String, dynamic>> profileRef = _db
        .collection('profiles')
        .doc(uid);
    try {
      // Step 1: reserve the username (rules allow create only when it is free).
      await usernameRef.set(<String, dynamic>{'uid': uid});
    } on Object catch (error) {
      throw _mapReservationError(error);
    }
    try {
      // Step 2: create the profile. Rules verify the reservation above.
      await profileRef.set(<String, dynamic>{
        'username': name,
        'display_name': displayName.trim(),
        'avatar_url': null,
        'avatar_base64': null,
        'bio': '',
        'favorite_genres': <String>[],
        'created_at': FieldValue.serverTimestamp(),
        'username_changed_at': null,
      });
    } on Object catch (error) {
      try {
        await usernameRef.delete();
      } on Object {
        // Best effort rollback.
      }
      throw _mapProfileError(error);
    }
    try {
      await user.updateDisplayName(displayName.trim());
    } on Object {
      // The profile row is the source of truth for the name.
    }
    final AccountProfile profile = AccountProfile(
      id: uid,
      username: name,
      displayName: displayName.trim(),
      createdAt: DateTime.now().toUtc(),
    );
    _cachedProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> changeUsername(String username) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final String next = username.trim().toLowerCase();
    final DocumentReference<Map<String, dynamic>> profileRef = _db
        .collection('profiles')
        .doc(uid);
    final DocumentReference<Map<String, dynamic>> nextRef = _db
        .collection('usernames')
        .doc(next);
    String old = '';
    try {
      final DocumentSnapshot<Map<String, dynamic>> profileSnap = await profileRef
          .get();
      final Map<String, dynamic>? data = profileSnap.data();
      if (data == null) throw const AuthFailure('not_authenticated');
      old = data['username'] as String? ?? '';
      if (old == next) {
        final AccountProfile? cached = _cachedProfile;
        if (cached != null) return cached;
      }
      final DateTime? changedAt = _dateOf(data['username_changed_at']);
      if (changedAt != null &&
          DateTime.now().toUtc().isBefore(
            changedAt.toUtc().add(const Duration(days: 30)),
          )) {
        throw const AuthFailure('username_cooldown');
      }
      final DocumentSnapshot<Map<String, dynamic>> taken = await nextRef.get();
      if (taken.exists && old != next) {
        throw const AuthFailure('username_taken');
      }
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
    if (old != next) {
      try {
        // Step 1: reserve the new username.
        await nextRef.set(<String, dynamic>{'uid': uid});
      } on Object catch (error) {
        throw _mapReservationError(error);
      }
      try {
        // Step 2: update the profile. Rules verify cooldown and reservation.
        await profileRef.update(<String, dynamic>{
          'username': next,
          'username_changed_at': FieldValue.serverTimestamp(),
        });
      } on Object catch (error) {
        try {
          await nextRef.delete();
        } on Object {
          // Best effort rollback.
        }
        throw _mapProfileError(error);
      }
      if (old.isNotEmpty) {
        try {
          await _db.collection('usernames').doc(old).delete();
        } on Object {
          // Best effort release of the old name.
        }
      }
    }
    AccountProfile profile = _cachedProfile ??
        AccountProfile(id: uid, username: next, displayName: '');
    profile = AccountProfile(
      id: uid,
      username: next,
      displayName: profile.displayName,
      avatarUrl: profile.avatarUrl,
      avatarBase64: profile.avatarBase64,
      bio: profile.bio,
      favoriteGenres: profile.favoriteGenres,
      country: profile.country,
      gender: profile.gender,
      createdAt: profile.createdAt,
      usernameChangedAt: DateTime.now().toUtc(),
    );
    _cachedProfile = profile;
    return profile;
  }

  AuthFailure _mapReservationError(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return const AuthFailure('username_taken');
    }
    return _mapProfileError(error);
  }

  @override
  Future<AccountProfile> updateProfile({
    String? displayName,
    String? bio,
    List<String>? favoriteGenres,
    String? country,
    String? gender,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final Map<String, dynamic> values = <String, dynamic>{
      'display_name': ?displayName,
      'bio': ?bio,
      'favorite_genres': ?favoriteGenres,
      if (country != null) 'country': country.isEmpty ? null : country,
      if (gender != null) 'gender': gender.isEmpty ? null : gender,
      if (clearAvatar) 'avatar_url': null,
      if (clearAvatar) 'avatar_base64': null,
      if (!clearAvatar && avatarUrl != null) 'avatar_url': avatarUrl,
      if (!clearAvatar && avatarUrl != null && avatarUrl != 'firestore')
        'avatar_base64': null,
    };
    if (values.isEmpty) {
      final AccountProfile? current = _cachedProfile;
      if (current != null) return current;
      throw const AuthFailure('unknown');
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('profiles')
          .doc(uid);
      await ref.update(values);
      if (displayName != null) {
        try {
          await user.updateDisplayName(displayName);
        } on Object {
          // The profile row is the source of truth for the name.
        }
      }
      final DocumentSnapshot<Map<String, dynamic>> doc = await ref.get();
      final Map<String, dynamic>? data = doc.data();
      if (data == null) throw const AuthFailure('unknown');
      final AccountProfile profile = AccountProfile.fromMap(<String, dynamic>{
        ...data,
        'id': uid,
      });
      _cachedProfile = profile;
      return profile;
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
  }

  @override
  Future<String> uploadAvatar({
    required String uid,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (bytes.length > 500 * 1024) throw const AuthFailure('photo_too_large');
    final String encoded = base64Encode(bytes);
    if (encoded.length > 700 * 1024) {
      throw const AuthFailure('photo_too_large');
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('profiles')
          .doc(uid);
      await ref.set(<String, dynamic>{
        'avatar_url': 'firestore',
        'avatar_base64': encoded,
      }, SetOptions(merge: true));
      final AccountProfile? cached = _cachedProfile;
      if (cached != null && cached.id == uid) {
        _cachedProfile = AccountProfile(
          id: cached.id,
          username: cached.username,
          displayName: cached.displayName,
          avatarUrl: 'firestore',
          avatarBase64: encoded,
          bio: cached.bio,
          favoriteGenres: cached.favoriteGenres,
          country: cached.country,
          gender: cached.gender,
          createdAt: cached.createdAt,
          usernameChangedAt: cached.usernameChangedAt,
        );
      }
      return 'firestore';
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
  }

  @override
  Future<void> removeAvatarObject(String path) async {
    // Avatars are stored inside the profile document, nothing else to remove.
  }

  @override
  Future<void> changeEmail(String newEmail) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    try {
      await user.verifyBeforeUpdateEmail(newEmail);
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw const AuthFailure('unavailable');
    }
    final Set<String> providers = <String>{
      for (final UserInfo info in user.providerData) info.providerId,
    };
    if (!providers.contains('password') && providers.isNotEmpty) {
      throw const AuthFailure('unavailable');
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    } on Object catch (error) {
      final AuthFailure failure = _mapGenericError(error);
      if (failure.code == 'invalid_credentials') {
        throw const AuthFailure('wrong_password');
      }
      throw failure;
    }
    try {
      await user.updatePassword(newPassword);
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> linkGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    try {
      if (FirebaseConfig.googleNativeEnabled) {
        final String idToken = await _googleIdToken();
        await user.linkWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
      } else {
        await user.linkWithProvider(GoogleAuthProvider());
      }
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  @override
  Future<void> unlinkGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final Set<String> providers = <String>{
      for (final UserInfo info in user.providerData) info.providerId,
    };
    if (!providers.contains('google.com') && !providers.contains('google')) {
      return;
    }
    if (providers.length <= 1) {
      throw const AuthFailure('last_identity');
    }
    try {
      await user.unlink('google.com');
    } on Object catch (error) {
      throw _mapGenericError(error);
    }
  }

  DateTime? _dateOf(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    return null;
  }

  AuthFailure _mapProfileError(Object error) {
    if (error is AuthFailure) return error;
    if (error is FirebaseException && error.plugin == 'cloud_firestore') {
      final String code = error.code;
      final String text = '${error.message ?? ''}'.toLowerCase();
      if (code == 'permission-denied' || text.contains('permission')) {
        if (text.contains('username_taken')) {
          return const AuthFailure('username_taken');
        }
        if (text.contains('cooldown')) {
          return const AuthFailure('username_cooldown');
        }
        return const AuthFailure('unknown');
      }
      if (code == 'unavailable' ||
          code == 'deadline-exceeded' ||
          text.contains('network')) {
        return const AuthFailure('network');
      }
    }
    return _mapGenericError(error);
  }

  AuthFailure _mapAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-login-credentials':
      case 'user-mismatch':
        return const AuthFailure('invalid_credentials');
      case 'email-already-in-use':
        return const AuthFailure('email_taken');
      case 'weak-password':
        return const AuthFailure('weak_password');
      case 'invalid-email':
        return const AuthFailure('email_invalid');
      case 'too-many-requests':
        return const AuthFailure('rate_limited');
      case 'user-disabled':
      case 'user-banned':
        return const AuthFailure('user_banned');
      case 'requires-recent-login':
        return const AuthFailure('reauth_required');
      case 'network-request-failed':
      case 'web-context-canceled-network':
        return const AuthFailure('network');
      case 'credential-already-in-use':
      case 'provider-already-linked':
      case 'account-exists-with-different-credential':
        return const AuthFailure('google_in_use');
      case 'no-such-provider':
        return const AuthFailure('last_identity');
      case 'cancelled-popup-request':
      case 'web-context-canceled':
      case 'popup-closed-by-user':
        return const AuthFailure('cancelled');
      case 'operation-not-allowed':
      case 'unauthorized-domain':
      case 'invalid-oauth-provider':
      case 'invalid-oauth-client-id':
        return const AuthFailure('google_config');
      case 'signup-disabled':
        return const AuthFailure('signup_disabled');
      case 'same-password':
        return const AuthFailure('same_password');
      default:
        return const AuthFailure('unknown');
    }
  }

  AuthFailure _mapGenericError(Object error) {
    if (error is AuthFailure) return error;
    if (error is FirebaseAuthException) return _mapAuthError(error);
    if (error is FirebaseException) {
      final String text = '${error.code} ${error.message ?? ''}'.toLowerCase();
      if (error.code == 'unavailable' ||
          error.code == 'deadline-exceeded' ||
          text.contains('network') ||
          text.contains('offline') ||
          text.contains('timeout') ||
          text.contains('socket')) {
        return const AuthFailure('network');
      }
      if (error.code == 'permission-denied') {
        return const AuthFailure('unknown');
      }
    }
    if (error is TimeoutException) return const AuthFailure('network');
    final String text = error.toString().toLowerCase();
    if (text.contains('socket') ||
        text.contains('failed host lookup') ||
        text.contains('connection') ||
        text.contains('network') ||
        text.contains('timeout') ||
        text.contains('offline') ||
        text.contains('unavailable')) {
      return const AuthFailure('network');
    }
    if (text.contains('permission-denied') || text.contains('unauthorized')) {
      return const AuthFailure('unknown');
    }
    return const AuthFailure('unknown');
  }
}
