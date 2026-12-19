import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_diagnostics.dart';

/// User-facing network quality.
enum NetworkQuality {
  online,
  weak,

  /// No network interface at all.
  offline,
}

/// Transport type of the current connection.
enum NetworkKind { none, wifi, mobile, ethernet, other, unknown }

class ConnectivityState {
  const ConnectivityState({
    this.quality = NetworkQuality.online,
    this.kind = NetworkKind.unknown,
  });

  final NetworkQuality quality;
  final NetworkKind kind;

  bool get isOnline => quality != NetworkQuality.offline;

  /// True on mobile data. Used by download Wi-Fi-only rules.
  bool get isMetered => kind == NetworkKind.mobile;
}

/// Maps the raw connectivity plugin results to a simple [NetworkKind].
NetworkKind networkKindFor(List<ConnectivityResult> results) {
  bool has(ConnectivityResult target) => results.contains(target);
  final Iterable<ConnectivityResult> usable = results.where(
    (ConnectivityResult result) =>
        result != ConnectivityResult.none &&
        result != ConnectivityResult.bluetooth,
  );
  if (usable.isEmpty) return NetworkKind.none;
  if (has(ConnectivityResult.mobile)) return NetworkKind.mobile;
  if (has(ConnectivityResult.wifi)) return NetworkKind.wifi;
  if (has(ConnectivityResult.ethernet)) return NetworkKind.ethernet;
  if (has(ConnectivityResult.vpn)) {
    return has(ConnectivityResult.wifi)
        ? NetworkKind.wifi
        : has(ConnectivityResult.ethernet)
        ? NetworkKind.ethernet
        : NetworkKind.other;
  }
  return NetworkKind.other;
}

final NotifierProvider<ConnectivityService, ConnectivityState>
connectivityProvider = NotifierProvider<ConnectivityService, ConnectivityState>(
  ConnectivityService.new,
);

/// One source of truth for connectivity across the app.
///
/// It follows the interface type from `connectivity_plus` and confirms real
/// reachability with one small request to a neutral endpoint. Probes are
/// throttled and only run on network changes, app resume and explicit
/// failure reports, never on a timer.
class ConnectivityService extends Notifier<ConnectivityState> {
  static const Duration probeTimeout = Duration(seconds: 4);
  static const Duration weakLatency = Duration(milliseconds: 2500);
  static const Duration minProbeGap = Duration(seconds: 10);
  static final Uri probeUri = Uri.parse(
    'https://connectivitycheck.gstatic.com/generate_204',
  );

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _pendingProbe;
  DateTime? _lastProbeAt;
  int _generation = 0;
  bool _disposed = false;
  bool _failedOnce = false;

  @override
  ConnectivityState build() {
    _disposed = false;
    _subscription = Connectivity().onConnectivityChanged.listen(
      _onResults,
      onError: (Object _) {},
    );
    unawaited(_refresh(force: true));
    ref.onDispose(() {
      _disposed = true;
      _generation++;
      _pendingProbe?.cancel();
      unawaited(_subscription?.cancel());
    });
    return const ConnectivityState();
  }

  /// Called when the app returns to the foreground.
  void onAppResumed() {
    final DateTime? last = _lastProbeAt;
    if (last == null || DateTime.now().difference(last) > minProbeGap) {
      unawaited(_refresh(force: true));
    }
  }

  /// Called by consumers when a request fails with a network error.
  void reportFailure() {
    unawaited(_refresh(force: false));
  }

  Future<void> _refresh({required bool force}) async {
    if (_disposed) return;
    final NetworkKind kind;
    try {
      kind = networkKindFor(await Connectivity().checkConnectivity());
    } on Object {
      return;
    }
    if (_disposed) return;
    if (kind == NetworkKind.none) {
      _failedOnce = false;
      _setState(const ConnectivityState(quality: NetworkQuality.offline, kind: NetworkKind.none));
      return;
    }
    _setState(ConnectivityState(quality: state.quality, kind: kind));
    if (!force && !_canProbeNow()) {
      _scheduleProbe();
      return;
    }
    await _probe(kind);
  }

  void _onResults(List<ConnectivityResult> results) {
    if (_disposed) return;
    final NetworkKind kind = networkKindFor(results);
    if (kind == NetworkKind.none) {
      _generation++;
      _pendingProbe?.cancel();
      _failedOnce = false;
      _setState(
        const ConnectivityState(
          quality: NetworkQuality.offline,
          kind: NetworkKind.none,
        ),
      );
      return;
    }
    _setState(
      ConnectivityState(
        quality: state.quality == NetworkQuality.offline
            ? NetworkQuality.online
            : state.quality,
        kind: kind,
      ),
    );
    if (_canProbeNow()) {
      unawaited(_probe(kind));
    } else {
      _scheduleProbe();
    }
  }

  bool _canProbeNow() {
    final DateTime? last = _lastProbeAt;
    return last == null || DateTime.now().difference(last) >= minProbeGap;
  }

  void _scheduleProbe() {
    if (_pendingProbe != null) return;
    final DateTime? last = _lastProbeAt;
    final Duration wait = last == null
        ? Duration.zero
        : minProbeGap - DateTime.now().difference(last);
    _pendingProbe = Timer(wait.isNegative ? Duration.zero : wait, () {
      _pendingProbe = null;
      if (_disposed) return;
      unawaited(_refresh(force: true));
    });
  }

  Future<void> _probe(NetworkKind kind) async {
    final int generation = ++_generation;
    _lastProbeAt = DateTime.now();
    final Stopwatch watch = Stopwatch()..start();
    final HttpClient client = HttpClient()
      ..connectionTimeout = probeTimeout
      ..idleTimeout = probeTimeout;
    bool reachable = false;
    try {
      final HttpClientRequest request = await client
          .getUrl(probeUri)
          .timeout(probeTimeout);
      request.followRedirects = false;
      final HttpClientResponse response = await request.close().timeout(
        probeTimeout,
      );
      await response.drain<void>().timeout(probeTimeout);
      reachable = response.statusCode >= 200 && response.statusCode < 400;
    } on Object {
      reachable = false;
    } finally {
      watch.stop();
      client.close(force: true);
    }
    if (_disposed || generation != _generation) return;
    if (kind == NetworkKind.none) return;
    if (!reachable) {
      if (!_failedOnce) {
        _failedOnce = true;
        AppDiagnostics.add(
          DiagnosticCategory.app,
          'connectivity_probe_failed kind=${kind.name}',
        );
      }
      _setState(ConnectivityState(quality: NetworkQuality.weak, kind: kind));
      return;
    }
    _failedOnce = false;
    final NetworkQuality quality = watch.elapsed > weakLatency
        ? NetworkQuality.weak
        : NetworkQuality.online;
    _setState(ConnectivityState(quality: quality, kind: kind));
  }

  void _setState(ConnectivityState next) {
    if (_disposed) return;
    if (next.quality == state.quality && next.kind == state.kind) return;
    state = next;
  }
}
