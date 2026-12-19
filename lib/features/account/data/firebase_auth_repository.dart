import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/firebase/firebase_config.dart';
import '../application/birth_date.dart';
import '../application/firebase_auth_errors.dart';
import '../application/username_rules.dart';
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

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');
  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _users.doc(uid);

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
    if (user.email != null &&
        user.email!.isNotEmpty &&
        providers.isEmpty &&
        user.phoneNumber == null) {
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

  String _providerLabel(User user) {
    final Set<String> providers = <String>{
      for (final UserInfo info in user.providerData) info.providerId,
    };
    if (providers.contains('google.com') || providers.contains('google')) {
      return 'google';
    }
    return 'password';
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
      final DocumentSnapshot<Map<String, dynamic>> doc = await _userDoc(
        user.uid,
      ).get();
      Map<String, dynamic>? data = doc.data();
      if (data == null) {
        data = await _migrateLegacyProfile(user);
      }
      if (data != null) {
        profile = AccountProfile.fromMap(<String, dynamic>{
          ...data,
          'id': user.uid,
        });
        _cachedProfile = profile;
      }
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

  /// Moves an account created under the old `profiles/{uid}` layout to
  /// `users/{uid}`. Returns the old map when the move cannot run now, so the
  /// user still gets a working session and the move retries next time.
  Future<Map<String, dynamic>?> _migrateLegacyProfile(User user) async {
    Map<String, dynamic>? legacy;
    try {
      final DocumentSnapshot<Map<String, dynamic>> old = await _db
          .collection('profiles')
          .doc(user.uid)
          .get();
      legacy = old.data();
    } on Object {
      return null;
    }
    if (legacy == null) return null;
    final AccountProfile oldProfile = AccountProfile.fromMap(<String, dynamic>{
      ...legacy,
      'id': user.uid,
    });
    final String name = sanitizeUsername(oldProfile.username);
    if (name.isEmpty || usernameIssue(name) != null) return legacy;
    final Map<String, dynamic> data = _buildUserData(
      username: name,
      displayName: oldProfile.displayName.isEmpty
          ? name
          : oldProfile.displayName,
      provider: _providerLabel(user),
      birthDate: oldProfile.birthDate,
      country: oldProfile.country,
      gender: oldProfile.gender,
      photo: oldProfile.hasUploadedAvatar
          ? _photoDataUrl(oldProfile.avatarBase64!)
          : null,
      avatarPreset: oldProfile.isPresetAvatar ? oldProfile.avatarUrl : null,
      bio: oldProfile.bio,
      usernameChangedAt: oldProfile.usernameChangedAt,
      createdAt: oldProfile.createdAt,
    );
    final DocumentReference<Map<String, dynamic>> userRef = _userDoc(user.uid);
    final DocumentReference<Map<String, dynamic>> nameRef = _usernames.doc(
      name,
    );
    bool skipped = false;
    try {
      await _db.runTransaction<void>((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> taken = await transaction
            .get(nameRef);
        if (taken.exists && taken.data()?['uid'] != user.uid) {
          skipped = true;
          return;
        }
        transaction.set(nameRef, <String, dynamic>{
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(userRef, data);
      });
    } on Object {
      return legacy;
    }
    if (skipped) return legacy;
    try {
      await _db.collection('profiles').doc(user.uid).delete();
    } on Object {
      // The old copy is harmless when it stays.
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> created = await userRef
          .get();
      return created.data() ?? legacy;
    } on Object {
      return legacy;
    }
  }

  String _photoDataUrl(String base64) => 'data:image/jpeg;base64,$base64';

  Map<String, dynamic> _buildUserData({
    required String username,
    required String displayName,
    required String provider,
    DateTime? birthDate,
    String? country,
    String? gender,
    String? photo,
    String? avatarPreset,
    String bio = '',
    DateTime? usernameChangedAt,
    DateTime? createdAt,
    bool includeCreated = true,
  }) {
    final Map<String, dynamic> data = <String, dynamic>{
      'username': username,
      'usernameLower': username,
      'displayName': displayName,
      'photo': photo,
      'avatarPreset': avatarPreset,
      'bio': bio,
      'birthDate': birthDate == null
          ? null
          : Timestamp.fromDate(
              DateTime.utc(birthDate.year, birthDate.month, birthDate.day),
            ),
      'country': (country == null || country.isEmpty) ? null : country,
      'gender': (gender == null || gender.isEmpty) ? null : gender,
      'termsAcceptedAt': FieldValue.serverTimestamp(),
      'ageConfirmed':
          birthDate != null && canRegisterWithBirthDate(birthDate),
      'usernameChangedAt': usernameChangedAt == null
          ? null
          : Timestamp.fromDate(usernameChangedAt.toUtc()),
      'updatedAt': FieldValue.serverTimestamp(),
      'provider': provider,
      'profileComplete': true,
    };
    if (includeCreated) {
      data['createdAt'] = createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt.toUtc());
    }
    return data;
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
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async {
    try {
      final UserCredential credential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      final User? user = credential.user;
      if (user == null) throw const AuthFailure('unknown');
      try {
        await createProfile(
          username: username,
          displayName: displayName,
          birthDate: birthDate,
          country: country,
          gender: gender,
          termsAccepted: termsAccepted,
        );
      } on Object {
        // Never leave a half-created account without a profile.
        try {
          await user.delete();
        } on Object {
          // Best effort rollback of the new auth account.
        }
        rethrow;
      }
      try {
        await user.updateDisplayName(displayName.trim());
      } on Object {
        // The profile document is the source of truth for the name.
      }
      try {
        await user.sendEmailVerification();
      } on Object {
        // The verify screen can resend the link.
      }
    } on AuthFailure {
      rethrow;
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
      final String idToken = await _googleIdToken();
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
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
      if (failure.code == 'rate_limited' || failure.code == 'network') {
        throw failure;
      }
      // Keep the response generic and do not reveal account existence.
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
  Future<void> reauthenticateWithPassword(String password) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw const AuthFailure('unavailable');
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on Object catch (error) {
      final AuthFailure failure = _mapGenericError(error);
      if (failure.code == 'invalid_credentials') {
        throw const AuthFailure('wrong_password');
      }
      throw failure;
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
      final DocumentSnapshot<Map<String, dynamic>> doc = await _userDoc(
        uid,
      ).get();
      final Map<String, dynamic>? data = doc.data();
      if (data != null) {
        username =
            (data['usernameLower'] as String?) ??
            (data['username'] as String?)?.toLowerCase();
      }
    } on Object {
      // Continue with the rest of the cleanup.
    }
    if (username == null) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> legacy = await _db
            .collection('profiles')
            .doc(uid)
            .get();
        username = (legacy.data()?['username'] as String?)?.toLowerCase();
      } on Object {
        // Ignore legacy cleanup failures.
      }
    }

    final List<DocumentReference<Map<String, dynamic>>> refs =
        <DocumentReference<Map<String, dynamic>>>[];
    if (username != null && username.isNotEmpty) {
      refs.add(_usernames.doc(username));
    }
    refs.add(_userDoc(uid));
    refs.add(_db.collection('profiles').doc(uid));
    for (final String collection in _syncCollections) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await _userDoc(uid)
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
    final String name = sanitizeUsername(username);
    if (usernameIssue(name) != null) return false;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _usernames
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
    required DateTime birthDate,
    String? country,
    String? gender,
    required bool termsAccepted,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final String name = sanitizeUsername(username);
    if (usernameIssue(name) != null) {
      throw const AuthFailure('username_invalid');
    }
    final String display = displayName.trim();
    if (display.length < 2) {
      throw const AuthFailure('display_name_required');
    }
    if (display.length > 30) {
      throw const AuthFailure('display_name_too_long');
    }
    final DateTime? normalized = normalizeBirthDate(birthDate);
    if (normalized == null) {
      throw const AuthFailure('birth_date_invalid');
    }
    if (!isAtLeastAge(normalized, minimumAccountAge)) {
      throw const AuthFailure('underage');
    }
    if (!termsAccepted) throw const AuthFailure('terms_required');
    final String provider = _providerLabel(user);
    final Map<String, dynamic> data = _buildUserData(
      username: name,
      displayName: display,
      provider: provider,
      birthDate: normalized,
      country: country,
      gender: gender,
    );
    final DocumentReference<Map<String, dynamic>> nameRef = _usernames.doc(
      name,
    );
    final DocumentReference<Map<String, dynamic>> userRef = _userDoc(uid);
    try {
      await _db.runTransaction<void>((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> taken = await transaction
            .get(nameRef);
        if (taken.exists && taken.data()?['uid'] != uid) {
          throw const AuthFailure('username_taken');
        }
        transaction.set(nameRef, <String, dynamic>{
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(userRef, data);
      });
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
    try {
      await user.updateDisplayName(display);
    } on Object {
      // The profile row is the source of truth for the name.
    }
    final AccountProfile profile = AccountProfile(
      id: uid,
      username: name,
      displayName: display,
      bio: '',
      birthDate: normalized,
      country: (country == null || country.isEmpty) ? null : country,
      gender: (gender == null || gender.isEmpty) ? null : gender,
      createdAt: DateTime.now().toUtc(),
      provider: provider,
    );
    _cachedProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> changeUsername(String username) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final String next = sanitizeUsername(username);
    final UsernameIssue? issue = usernameIssue(next);
    if (issue != null) throw const AuthFailure('username_invalid');
    final DocumentReference<Map<String, dynamic>> userRef = _userDoc(uid);
    final DocumentReference<Map<String, dynamic>> nextRef = _usernames.doc(
      next,
    );
    String old = '';
    try {
      await _db.runTransaction<void>((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> snap = await transaction
            .get(userRef);
        final Map<String, dynamic>? data = snap.data();
        if (data == null) throw const AuthFailure('not_authenticated');
        old =
            (data['usernameLower'] as String?) ??
            sanitizeUsername(data['username'] as String? ?? '');
        final DateTime? changedAt = _dateOf(
          data['usernameChangedAt'] ?? data['username_changed_at'],
        );
        if (changedAt != null &&
            DateTime.now().toUtc().isBefore(
              changedAt.toUtc().add(const Duration(days: 30)),
            )) {
          throw const AuthFailure('username_cooldown');
        }
        if (old == next) return;
        final DocumentSnapshot<Map<String, dynamic>> taken = await transaction
            .get(nextRef);
        if (taken.exists && taken.data()?['uid'] != uid) {
          throw const AuthFailure('username_taken');
        }
        transaction.set(nextRef, <String, dynamic>{
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(userRef, <String, dynamic>{
          'username': next,
          'usernameLower': next,
          'usernameChangedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (old.isNotEmpty) {
          transaction.delete(_usernames.doc(old));
        }
      });
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
    if (old == next) {
      final AccountProfile? cached = _cachedProfile;
      if (cached != null) return cached;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await userRef.get();
      final Map<String, dynamic>? data = doc.data();
      if (data != null) {
        final AccountProfile profile = AccountProfile.fromMap(<String, dynamic>{
          ...data,
          'id': uid,
        });
        _cachedProfile = profile;
        return profile;
      }
    } on Object {
      // Fall back to the cached copy below.
    }
    AccountProfile profile =
        _cachedProfile ??
        AccountProfile(id: uid, username: next, displayName: '');
    profile = AccountProfile(
      id: uid,
      username: next,
      displayName: profile.displayName,
      avatarUrl: profile.avatarUrl,
      avatarBase64: profile.avatarBase64,
      bio: profile.bio,
      birthDate: profile.birthDate,
      country: profile.country,
      gender: profile.gender,
      createdAt: profile.createdAt,
      usernameChangedAt: DateTime.now().toUtc(),
      provider: profile.provider,
    );
    _cachedProfile = profile;
    return profile;
  }

  @override
  Future<AccountProfile> updateProfile({
    String? displayName,
    String? bio,
    DateTime? birthDate,
    String? country,
    String? gender,
    String? avatarUrl,
    bool clearAvatar = false,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    final String uid = user.uid;
    final Map<String, dynamic> values = <String, dynamic>{
      if (displayName != null) 'displayName': displayName.trim(),
      if (bio != null) 'bio': bio.trim(),
      if (birthDate != null) 'birthDate': Timestamp.fromDate(
        DateTime.utc(birthDate.year, birthDate.month, birthDate.day),
      ),
      if (birthDate != null)
        'ageConfirmed': canRegisterWithBirthDate(birthDate),
      if (country != null) 'country': country.isEmpty ? null : country,
      if (gender != null) 'gender': gender.isEmpty ? null : gender,
      if (clearAvatar) 'avatarPreset': null,
      if (clearAvatar) 'photo': null,
      if (!clearAvatar && avatarUrl != null && avatarUrl.startsWith('preset:'))
        'avatarPreset': avatarUrl,
      if (!clearAvatar && avatarUrl != null && avatarUrl.startsWith('preset:'))
        'photo': null,
      if (!clearAvatar && avatarUrl != null && avatarUrl == 'firestore')
        'avatarPreset': null,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      final DocumentReference<Map<String, dynamic>> ref = _userDoc(uid);
      await ref.update(values);
      if (displayName != null) {
        try {
          await user.updateDisplayName(displayName.trim());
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
    if (bytes.length > 70 * 1024) throw const AuthFailure('photo_too_large');
    final String encoded = base64Encode(bytes);
    final String photo = _photoDataUrl(encoded);
    // Firestore rules accept a photo data URL up to 100000 characters.
    if (photo.length > 100000) throw const AuthFailure('photo_too_large');
    try {
      final DocumentReference<Map<String, dynamic>> ref = _userDoc(uid);
      await ref.set(<String, dynamic>{
        'photo': photo,
        'avatarPreset': null,
        'updatedAt': FieldValue.serverTimestamp(),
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
          birthDate: cached.birthDate,
          country: cached.country,
          gender: cached.gender,
          createdAt: cached.createdAt,
          usernameChangedAt: cached.usernameChangedAt,
          provider: cached.provider,
        );
      }
      return 'firestore';
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
  }

  @override
  Future<void> removeAvatarObject(String path) async {
    // Avatars live inside the user document; nothing else to remove.
  }

  @override
  Future<void> changeEmail(String newEmail, {String? currentPassword}) async {
    final User? user = _auth.currentUser;
    if (user == null) throw const AuthFailure('not_authenticated');
    if (currentPassword != null && currentPassword.isNotEmpty) {
      await reauthenticateWithPassword(currentPassword);
    }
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
      final String idToken = await _googleIdToken();
      await user.linkWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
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
      final String text = (error.message ?? '').toLowerCase();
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
    return AuthFailure(authFailureCodeForFirebase(error.code) ?? 'unknown');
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
