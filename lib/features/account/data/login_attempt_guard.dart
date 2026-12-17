import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists failed sign-in attempts in encrypted storage, so reopening the app
/// cannot bypass the one-minute wait after five failures.
class LoginAttemptGuard {
  LoginAttemptGuard({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const int maxAttempts = 5;
  static const Duration lockDuration = Duration(seconds: 60);
  static const String _attemptsKey = 'mlord.auth.failedAttempts';
  static const String _lockUntilKey = 'mlord.auth.lockUntil';

  final FlutterSecureStorage _storage;

  Future<Duration?> remainingLock() async {
    try {
      final String? raw = await _storage.read(key: _lockUntilKey);
      if (raw == null) return null;
      final int? untilMs = int.tryParse(raw);
      if (untilMs == null) return null;
      final DateTime until = DateTime.fromMillisecondsSinceEpoch(untilMs);
      final Duration left = until.difference(DateTime.now());
      if (left <= Duration.zero) {
        await _storage.delete(key: _lockUntilKey);
        await _storage.delete(key: _attemptsKey);
        return null;
      }
      return left;
    } on Object {
      return null;
    }
  }

  /// Records one failure. Returns the lock duration if this failure triggered
  /// the wait, otherwise null.
  Future<Duration?> recordFailure() async {
    try {
      final String? raw = await _storage.read(key: _attemptsKey);
      final int count = (int.tryParse(raw ?? '') ?? 0) + 1;
      if (count >= maxAttempts) {
        final DateTime until = DateTime.now().add(lockDuration);
        await _storage.write(
          key: _lockUntilKey,
          value: until.millisecondsSinceEpoch.toString(),
        );
        await _storage.delete(key: _attemptsKey);
        return lockDuration;
      }
      await _storage.write(key: _attemptsKey, value: count.toString());
      return null;
    } on Object {
      return null;
    }
  }

  Future<void> reset() async {
    try {
      await _storage.delete(key: _attemptsKey);
      await _storage.delete(key: _lockUntilKey);
    } on Object {
      // Best effort.
    }
  }
}
