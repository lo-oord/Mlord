import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the permission prompt, so it is shown once in the app's life.
class DownloadPermissionStore {
  DownloadPermissionStore(this._prefs);

  static const String _seenKey = 'downloads.permissions.seen';
  static const String _neverKey = 'downloads.permissions.never';

  final SharedPreferences _prefs;

  bool get seen => _prefs.getBool(_seenKey) ?? false;
  bool get never => _prefs.getBool(_neverKey) ?? false;
  bool get shouldShow => !seen && !never;

  Future<void> markSeen() => _prefs.setBool(_seenKey, true);

  Future<void> setNever(bool value) async {
    await _prefs.setBool(_neverKey, value);
    if (value) await _prefs.setBool(_seenKey, true);
  }
}
