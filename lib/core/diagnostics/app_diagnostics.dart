import 'package:flutter/foundation.dart';

/// Category of a diagnostic entry, used to filter the in-app ring buffer.
enum DiagnosticCategory { app, source, download, sync, account, storage }

class DiagnosticEntry {
  const DiagnosticEntry({
    required this.time,
    required this.category,
    required this.message,
  });

  final DateTime time;
  final DiagnosticCategory category;

  /// Short technical text. Never put emails, tokens or user content here.
  final String message;
}

/// Small bounded in-memory log for troubleshooting.
///
/// It keeps the last [maxEntries] technical messages, never persists or
/// uploads them, and only echoes to the debug console in debug builds.
abstract final class AppDiagnostics {
  static const int maxEntries = 60;
  static final List<DiagnosticEntry> _entries = <DiagnosticEntry>[];

  static List<DiagnosticEntry> get entries =>
      List<DiagnosticEntry>.unmodifiable(_entries);

  static void add(DiagnosticCategory category, String message) {
    final String clean = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return;
    final String clipped = clean.length > 200 ? clean.substring(0, 200) : clean;
    if (_entries.isNotEmpty &&
        _entries.last.category == category &&
        _entries.last.message == clipped) {
      return;
    }
    _entries.add(
      DiagnosticEntry(
        time: DateTime.now(),
        category: category,
        message: clipped,
      ),
    );
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }
    if (kDebugMode) {
      debugPrint('[${category.name}] $clipped');
    }
  }

  static void clear() => _entries.clear();
}

/// Measures the cold start until the first frame is ready.
abstract final class StartupTrace {
  static final Stopwatch _stopwatch = Stopwatch()..start();

  static int get elapsedMilliseconds => _stopwatch.elapsedMilliseconds;

  static void markFirstFrame() {
    _stopwatch.stop();
    AppDiagnostics.add(
      DiagnosticCategory.app,
      'first_frame_ms=${_stopwatch.elapsedMilliseconds}',
    );
  }
}
