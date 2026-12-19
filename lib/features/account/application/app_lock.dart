import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/preferences_provider.dart';

class AppLockState {
  const AppLockState({required this.enabled, required this.locked});

  final bool enabled;
  final bool locked;

  AppLockState copyWith({bool? enabled, bool? locked}) => AppLockState(
    enabled: enabled ?? this.enabled,
    locked: locked ?? this.locked,
  );
}

/// Optional biometric app lock stored only on this device.
class AppLockController extends Notifier<AppLockState> {
  static const String _enabledKey = 'applock.enabled';

  late SharedPreferences _prefs;
  final LocalAuthentication _auth = LocalAuthentication();
  DateTime? _backgroundedAt;

  @override
  AppLockState build() {
    _prefs = ref.read(sharedPreferencesProvider);
    final bool enabled = _prefs.getBool(_enabledKey) ?? false;
    return AppLockState(enabled: enabled, locked: enabled);
  }

  Future<bool> isAvailable() async {
    try {
      final bool supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final bool canCheck = await _auth.canCheckBiometrics;
      final List<BiometricType> types = await _auth.getAvailableBiometrics();
      return canCheck || types.isNotEmpty;
    } on Object {
      return false;
    }
  }

  Future<bool> _authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } on Object {
      return false;
    }
  }

  Future<bool> enable(String reason) async {
    if (!await isAvailable()) return false;
    final bool ok = await _authenticate(reason);
    if (!ok) return false;
    await _prefs.setBool(_enabledKey, true);
    state = const AppLockState(enabled: true, locked: false);
    return true;
  }

  Future<void> disable() async {
    await _prefs.setBool(_enabledKey, false);
    state = const AppLockState(enabled: false, locked: false);
  }

  Future<bool> unlock(String reason) async {
    // Never trap the user when the device has no usable biometrics.
    if (!await isAvailable()) {
      state = state.copyWith(locked: false);
      return true;
    }
    final bool ok = await _authenticate(reason);
    if (!ok) return false;
    state = state.copyWith(locked: false);
    return true;
  }

  void onPaused() {
    if (state.enabled) _backgroundedAt = DateTime.now();
  }

  void onResumed() {
    if (!state.enabled || state.locked) return;
    final DateTime? at = _backgroundedAt;
    _backgroundedAt = null;
    if (at == null ||
        DateTime.now().difference(at) >= const Duration(minutes: 1)) {
      state = state.copyWith(locked: true);
    }
  }
}

final NotifierProvider<AppLockController, AppLockState> appLockProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);
