import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../domain/account_auth_state.dart';
import '../domain/account_profile.dart';
import '../domain/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  AccountProfile? _cachedProfile;
  bool _googleInitialized = false;

  @override
  Stream<AuthSignal> get signals =>
      _client.auth.onAuthStateChange.map<AuthSignal>(
        (AuthState state) => AuthSignal(
          passwordRecovery: state.event == AuthChangeEvent.passwordRecovery,
        ),
      );

  @override
  Future<AccountAuthState> refresh() => _resolve(_client.auth.currentSession);

  Future<AccountAuthState> _resolve(Session? session) async {
    final User? user = session?.user;
    if (user == null) {
      _cachedProfile = null;
      return const AccountAuthState.guest();
    }

    if (user.emailConfirmedAt == null) {
      return AccountAuthState(status: AccountStatus.unverified, user: user);
    }

    AccountProfile? profile = _cachedProfile?.id == user.id
        ? _cachedProfile
        : null;
    bool fetched = false;
    try {
      final Map<String, dynamic>? row = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      profile = row == null ? null : AccountProfile.fromMap(row);
      _cachedProfile = profile;
      fetched = true;
    } on Object {
      // Offline or temporary error: keep the cached profile or stay signed in.
    }

    if (profile == null) {
      if (!fetched) {
        return AccountAuthState(
          status: AccountStatus.authenticated,
          user: user,
        );
      }
      return AccountAuthState(
        status: AccountStatus.needsProfile,
        user: user,
      );
    }
    return AccountAuthState(
      status: AccountStatus.authenticated,
      user: user,
      profile: profile,
    );
  }

  Future<void> _ensureGoogle() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: SupabaseConfig.googleWebClientId,
    );
    _googleInitialized = true;
  }

  Future<String> _googleIdToken() async {
    if (!SupabaseConfig.googleEnabled) {
      throw const AuthFailure('google_config');
    }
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
      await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: SupabaseConfig.redirectUri,
        data: <String, dynamic>{
          'username': username,
          'display_name': displayName,
          'age_confirmed': true,
          'terms_accepted': true,
        },
      );
    } on Object catch (error) {
      final AuthFailure failure = _mapError(error);
      // Never reveal whether an email is already registered.
      if (failure.code == 'email_taken') return;
      throw failure;
    }
  }

  @override
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    final String idToken = await _googleIdToken();
    try {
      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: SupabaseConfig.redirectUri,
      );
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: SupabaseConfig.redirectUri,
      );
    } on Object catch (error) {
      final AuthFailure failure = _mapError(error);
      // Keep the response generic and do not reveal account existence.
      if (failure.code == 'rate_limited' || failure.code == 'network') {
        throw failure;
      }
    }
  }

  @override
  Future<void> updatePassword(String password) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: password));
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignOutQuietly();
    try {
      await _client.auth.signOut();
    } on Object {
      try {
        await _client.auth.signOut(scope: SignOutScope.local);
      } on Object {
        // The session is already gone.
      }
    }
    _cachedProfile = null;
  }

  @override
  Future<void> deleteAccount() async {
    final Session? session = _client.auth.currentSession;
    final String? token = session?.accessToken;
    if (token == null) throw const AuthFailure('not_authenticated');
    try {
      final http.Response response = await http
          .post(
            Uri.parse('${SupabaseConfig.url}/functions/v1/delete-account'),
            headers: <String, String>{
              'Authorization': 'Bearer $token',
              'apikey': SupabaseConfig.anonKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{'confirm': true}),
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const AuthFailure('delete_failed');
      }
    } on AuthFailure {
      rethrow;
    } on SocketException {
      throw const AuthFailure('network');
    } on TimeoutException {
      throw const AuthFailure('network');
    } on http.ClientException {
      throw const AuthFailure('network');
    } on Object {
      throw const AuthFailure('delete_failed');
    }
    await signOut();
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    try {
      final dynamic result = await _client.rpc(
        'is_username_available',
        params: <String, dynamic>{'p_username': username},
      );
      return result == true;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<AccountProfile> createProfile({
    required String username,
    required String displayName,
    required bool ageConfirmed,
    required bool termsAccepted,
  }) async {
    try {
      final dynamic data = await _client.rpc(
        'create_profile',
        params: <String, dynamic>{
          'p_username': username,
          'p_display_name': displayName,
          'p_age_confirmed': ageConfirmed,
          'p_terms_accepted': termsAccepted,
        },
      );
      final AccountProfile profile = _profileFromRpc(data);
      _cachedProfile = profile;
      return profile;
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
  }

  @override
  Future<AccountProfile> changeUsername(String username) async {
    try {
      final dynamic data = await _client.rpc(
        'change_username',
        params: <String, dynamic>{'p_new_username': username},
      );
      final AccountProfile profile = _profileFromRpc(data);
      _cachedProfile = profile;
      return profile;
    } on AuthFailure {
      rethrow;
    } on Object catch (error) {
      throw _mapProfileError(error);
    }
  }

  AccountProfile _profileFromRpc(dynamic data) {
    if (data is Map<String, dynamic>) return AccountProfile.fromMap(data);
    if (data is Map) return AccountProfile.fromMap(Map<String, dynamic>.from(data));
    throw const AuthFailure('unknown');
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
    final String? uid = _client.auth.currentUser?.id;
    if (uid == null) throw const AuthFailure('not_authenticated');
    final Map<String, dynamic> values = <String, dynamic>{
      'display_name': ?displayName,
      'bio': ?bio,
      'favorite_genres': ?favoriteGenres,
      if (country != null) 'country': country.isEmpty ? null : country,
      if (gender != null) 'gender': gender.isEmpty ? null : gender,
      if (clearAvatar) 'avatar_url': null,
      if (!clearAvatar && avatarUrl != null) 'avatar_url': avatarUrl,
    };
    if (values.isEmpty) {
      final AccountProfile? current = _cachedProfile;
      if (current != null) return current;
      throw const AuthFailure('unknown');
    }
    try {
      final Map<String, dynamic> row = await _client
          .from('profiles')
          .update(values)
          .eq('id', uid)
          .select()
          .single();
      final AccountProfile profile = AccountProfile.fromMap(row);
      _cachedProfile = profile;
      return profile;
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
    final String ext = switch (contentType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    final String path =
        '$uid/avatar-${DateTime.now().millisecondsSinceEpoch}.$ext';
    try {
      await _client.storage
          .from('avatars')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );
      return path;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> removeAvatarObject(String path) async {
    if (path.isEmpty) return;
    try {
      await _client.storage.from('avatars').remove(<String>[path]);
    } on Object {
      // Removing an old file is best effort.
    }
  }

  @override
  Future<void> changeEmail(String newEmail) async {
    try {
      await _client.auth.updateUser(
        UserAttributes(email: newEmail),
        emailRedirectTo: SupabaseConfig.redirectUri,
      );
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User? user = _client.auth.currentUser;
    final String? email = user?.email;
    if (email == null || email.isEmpty) {
      throw const AuthFailure('unavailable');
    }
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );
    } on Object catch (error) {
      final AuthFailure failure = _mapError(error);
      if (failure.code == 'invalid_credentials') {
        throw const AuthFailure('wrong_password');
      }
      throw failure;
    }
    try {
      await _client.auth.updateUser(
        UserAttributes(
          password: newPassword,
          currentPassword: currentPassword,
        ),
      );
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> linkGoogle() async {
    final String idToken = await _googleIdToken();
    try {
      await _client.auth.linkIdentityWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      await refresh();
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> unlinkGoogle() async {
    final User? user = _client.auth.currentUser;
    final List<UserIdentity> identities = user?.identities ?? <UserIdentity>[];
    final Iterable<UserIdentity> google = identities.where(
      (UserIdentity identity) => identity.provider == 'google',
    );
    if (google.isEmpty) return;
    if (identities.length <= 1) {
      throw const AuthFailure('last_identity');
    }
    try {
      await _client.auth.unlinkIdentity(google.first);
      await refresh();
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  AuthFailure _mapProfileError(Object error) {
    if (error is AuthFailure) return error;
    if (error is PostgrestException) {
      final String text = '${error.message} ${error.details ?? ''}'.toLowerCase();
      if (text.contains('username_taken') || error.code == '23505') {
        return const AuthFailure('username_taken');
      }
      if (text.contains('username_cooldown')) {
        return const AuthFailure('username_cooldown');
      }
      if (text.contains('username_invalid')) {
        return const AuthFailure('username_invalid');
      }
      if (text.contains('terms_required')) {
        return const AuthFailure('terms_required');
      }
      if (text.contains('display_name_too_long')) {
        return const AuthFailure('display_name_too_long');
      }
      if (text.contains('display_name_required')) {
        return const AuthFailure('display_name_required');
      }
      if (text.contains('not_authenticated')) {
        return const AuthFailure('not_authenticated');
      }
    }
    return _mapError(error);
  }

  AuthFailure _mapError(Object error) {
    if (error is AuthFailure) return error;
    if (error is AuthRetryableFetchException) {
      return const AuthFailure('network');
    }
    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return const AuthFailure('network');
    }
    if (error is AuthException) {
      final String code = error.code ?? '';
      final String message = error.message.toLowerCase();
      if (code == 'invalid_credentials' ||
          message.contains('invalid login credentials')) {
        return const AuthFailure('invalid_credentials');
      }
      if (code == 'email_not_confirmed' ||
          message.contains('email not confirmed')) {
        return const AuthFailure('email_not_confirmed');
      }
      if (code == 'over_email_send_rate_limit' ||
          code == 'over_request_rate_limit' ||
          code == 'rate_limit' ||
          error.statusCode == '429' ||
          message.contains('rate limit') ||
          message.contains('security purposes')) {
        return const AuthFailure('rate_limited');
      }
      if (code == 'weak_password' || message.contains('password should be')) {
        return const AuthFailure('weak_password');
      }
      if (code == 'email_address_invalid' ||
          message.contains('invalid email') ||
          message.contains('unable to validate email')) {
        return const AuthFailure('email_invalid');
      }
      if (code == 'same_password' ||
          message.contains('should be different')) {
        return const AuthFailure('same_password');
      }
      if (code == 'user_already_exists' || code == 'email_exists') {
        return const AuthFailure('email_taken');
      }
      if (code == 'reauthentication_needed') {
        return const AuthFailure('reauth_required');
      }
      if (code == 'signup_disabled') {
        return const AuthFailure('signup_disabled');
      }
      if (code == 'user_banned') {
        return const AuthFailure('user_banned');
      }
      return const AuthFailure('unknown');
    }
    final String text = error.toString().toLowerCase();
    if (text.contains('socket') ||
        text.contains('failed host lookup') ||
        text.contains('connection') ||
        text.contains('network') ||
        text.contains('timeout')) {
      return const AuthFailure('network');
    }
    if (text.contains('username_taken') || text.contains('duplicate key')) {
      return const AuthFailure('username_taken');
    }
    return const AuthFailure('unknown');
  }
}
