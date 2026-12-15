import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/manga_source.dart';
import 'sources_providers.dart';

enum SourceHealth { unknown, working, slow, down }

class SourceHealthResult {
  const SourceHealthResult({
    this.health = SourceHealth.unknown,
    this.latency,
    this.checkedAt,
  });

  final SourceHealth health;
  final Duration? latency;
  final DateTime? checkedAt;
}

/// Health of every source, kept for five minutes and refreshed by the user.
class SourceHealthNotifier extends Notifier<Map<String, SourceHealthResult>> {
  static const Duration _ttl = Duration(minutes: 5);
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _slow = Duration(seconds: 4);

  bool _running = false;

  @override
  Map<String, SourceHealthResult> build() => <String, SourceHealthResult>{};

  bool get isChecking => _running;

  Future<void> checkAll({bool force = false}) async {
    if (_running) return;
    _running = true;
    state = <String, SourceHealthResult>{...state};
    try {
      final List<MangaSource> sources = ref.read(sourceRegistryProvider).all;
      // Two requests at a time keep the page light.
      for (int start = 0; start < sources.length; start += 2) {
        final List<MangaSource> batch = sources
            .skip(start)
            .take(2)
            .toList(growable: false);
        await Future.wait(<Future<void>>[
          for (final MangaSource source in batch)
            _check(source, force: force),
        ]);
      }
    } finally {
      _running = false;
      state = <String, SourceHealthResult>{...state};
    }
  }

  Future<void> _check(MangaSource source, {required bool force}) async {
    final String id = source.info.id;
    final SourceHealthResult? previous = state[id];
    final DateTime? at = previous?.checkedAt;
    if (!force &&
        at != null &&
        DateTime.now().difference(at) < _ttl &&
        previous?.health != SourceHealth.unknown) {
      return;
    }
    final Stopwatch watch = Stopwatch()..start();
    SourceHealth health = SourceHealth.working;
    try {
      final List<Object?> pages = await source
          .fetchLatestManga(page: 1)
          .timeout(_timeout);
      if (pages.isEmpty) {
        health = SourceHealth.down;
      } else if (watch.elapsed > _slow) {
        health = SourceHealth.slow;
      }
    } on Object {
      health = SourceHealth.down;
    } finally {
      watch.stop();
    }
    state = <String, SourceHealthResult>{
      ...state,
      id: SourceHealthResult(
        health: health,
        latency: watch.elapsed,
        checkedAt: DateTime.now(),
      ),
    };
  }
}

final NotifierProvider<SourceHealthNotifier, Map<String, SourceHealthResult>>
sourceHealthProvider =
    NotifierProvider<SourceHealthNotifier, Map<String, SourceHealthResult>>(
      SourceHealthNotifier.new,
    );

/// Counts network failures of the active source in this session.
class SourceFailureNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void report() => state = state + 1;

  void reset() {
    if (state != 0) state = 0;
  }
}

final NotifierProvider<SourceFailureNotifier, int> sourceFailuresProvider =
    NotifierProvider<SourceFailureNotifier, int>(SourceFailureNotifier.new);

/// Shows the "try another source" hint once in this session.
class SourceHintNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void showOnce() => state = true;
}

final NotifierProvider<SourceHintNotifier, bool> sourceHintShownProvider =
    NotifierProvider<SourceHintNotifier, bool>(SourceHintNotifier.new);
