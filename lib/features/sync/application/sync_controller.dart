import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/preferences_provider.dart';
import '../../account/domain/account_auth_state.dart';
import '../../library/application/bookmark_providers.dart';
import '../../library/application/library_providers.dart';
import '../../library/application/reading_providers.dart';
import '../../library/domain/bookmark.dart';
import '../../library/domain/library_entry.dart';
import '../../reader/application/reader_progress_providers.dart';
import '../../reader/application/reading_history_providers.dart';
import '../../reader/application/reading_stats_providers.dart';
import '../../reader/domain/reader_progress.dart';
import '../../reader/domain/reading_history_item.dart';
import '../../reader/domain/reading_stats.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/domain/app_settings.dart';
import '../data/sync_remote_api.dart';
import '../data/sync_store.dart';
import '../domain/sync_mappers.dart';
import '../domain/sync_merge.dart';
import '../domain/sync_models.dart';
import '../domain/sync_settings.dart';
import 'sync_hooks.dart';

/// Owns the offline-first sync engine: outbox, pull cursor, merge, conflict
/// resolution, retry backoff and the visible sync state.
class SyncController extends Notifier<SyncUiState> implements SyncChangeSink {
  late SharedPreferences _prefs;
  late SyncStore _store;
  late SyncMeta _meta;
  List<SyncOutboxItem> _outbox = <SyncOutboxItem>[];
  SyncRemoteApi? _api;
  String? _uid;
  String? _activeUid;
  bool _disposed = false;
  bool _initialized = false;
  bool _initializing = false;
  bool _syncing = false;
  bool _rerun = false;
  bool _syncEnabled = true;
  bool _online = true;
  bool _clockSynced = false;
  bool _firstSyncAnnounced = false;
  int _generation = 0;
  int _clockOffsetMs = 0;
  DateTime _lastIssuedAt = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  DateTime? _lastAttemptAt;
  DateTime? _lastCleanupAt;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _debounce;
  Timer? _retryTimer;
  Timer? _intervalTimer;

  @override
  SyncUiState build() {
    _prefs = ref.read(sharedPreferencesProvider);
    _store = SyncStore(_prefs);
    _meta = _store.readMeta();
    _outbox = _store.readOutbox();
    _connectivitySub = Connectivity().onConnectivityChanged.listen(
      _onConnectivity,
      onError: (Object _) {},
    );
    unawaited(_checkInitialConnectivity());
    ref.onDispose(() {
      _disposed = true;
      _generation++;
      SyncHooks.instance.detach(this);
      _debounce?.cancel();
      _retryTimer?.cancel();
      _intervalTimer?.cancel();
      unawaited(_connectivitySub?.cancel());
    });
    return SyncUiState(
      enabled: true,
      pendingCount: _outbox.length,
      lastSyncedAt: _meta.lastSyncedAt,
    );
  }

  // --------------------------------------------------------------- lifecycle

  Future<void> _checkInitialConnectivity() async {
    try {
      final List<ConnectivityResult> results =
          await Connectivity().checkConnectivity();
      _online = !results.every(
        (ConnectivityResult result) => result == ConnectivityResult.none,
      );
      if (!_online) _emit(offline: true);
    } on Object {
      _online = true;
    }
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    final bool online = !results.every(
      (ConnectivityResult result) => result == ConnectivityResult.none,
    );
    final bool regained = online && !_online;
    _online = online;
    if (!online) {
      _emit(offline: true);
      return;
    }
    _emit(offline: false);
    if (regained && _uid != null && _syncEnabled) {
      unawaited(_runCycle(force: true));
    }
  }

  /// Called by the app when the account state changes.
  void handleAccount(AccountAuthState account) {
    if (_disposed) return;
    final String? uid = account.uid;
    if (account.status != AccountStatus.authenticated || uid == null) {
      _stopForGuest();
      return;
    }
    if (_activeUid == uid && _api != null) return;
    _startForUser(uid);
  }

  /// Called on app resume. Syncs at most once every two minutes.
  void onAppResumed() {
    if (_uid == null || _api == null || !_syncEnabled) return;
    if (!_initialized) {
      unawaited(_ensureInitialized());
      return;
    }
    _scheduleSync();
  }

  void _startForUser(String uid) {
    _generation++;
    _activeUid = uid;
    _uid = uid;
    _initialized = false;
    _initializing = false;
    _syncing = false;
    _rerun = false;
    _clockSynced = false;
    _firstSyncAnnounced = false;
    _api = SyncRemoteApi();
    _meta = _store.readMeta();
    _outbox = _store.readOutbox();
    _syncEnabled = _store.enabledFor(uid);
    if (_meta.lastUserId != null && _meta.lastUserId != uid) {
      _meta.cursors.clear();
    }
    SyncHooks.instance.attach(this);
    _emit(
      enabled: _syncEnabled,
      pendingCount: _outbox.length,
      lastSyncedAt: _meta.lastSyncedAt,
      needsReauth: false,
      clearConflict: true,
      syncing: false,
      offline: !_online,
      busy: false,
    );
    unawaited(_ensureInitialized());
  }

  void _stopForGuest() {
    if (_activeUid == null && _uid == null) return;
    _generation++;
    _activeUid = null;
    _uid = null;
    _api = null;
    _initialized = false;
    _initializing = false;
    _syncing = false;
    _rerun = false;
    _debounce?.cancel();
    _retryTimer?.cancel();
    _intervalTimer?.cancel();
    SyncHooks.instance.detach(this);
    _outbox = _store.readOutbox();
    _meta = _store.readMeta();
    _syncEnabled = true;
    if (!_disposed) {
      state = SyncUiState(
        pendingCount: _outbox.length,
        lastSyncedAt: null,
      );
    }
  }

  // ------------------------------------------------------------ local hooks

  @override
  void onLocalChange(
    SyncTable table,
    String key, {
    LibraryEntry? removedEntry,
    Bookmark? removedBookmark,
    bool bumpStats = false,
  }) {
    if (_uid == null || _api == null) return;
    final DateTime now = _nextTimestamp();
    Map<String, dynamic>? row;
    String operation = 'upsert';
    if (table == SyncTable.libraryEntries) {
      if (removedEntry != null) {
        row = deletedLibraryRow(key, now);
        operation = 'delete';
      } else {
        row = _localRow(SyncTable.libraryEntries, key, now);
      }
    } else if (table == SyncTable.bookmarks) {
      if (removedBookmark != null) {
        row = tombstoneBookmarkRow(removedBookmark, now);
        operation = 'delete';
      } else {
        row = _localRow(SyncTable.bookmarks, key, now);
      }
    } else {
      row = _localRow(table, key, now);
    }
    if (row == null) return;
    _enqueue(
      table,
      key,
      operation,
      row,
      now,
      persist: true,
    );
    _scheduleDebouncedSync();
  }

  Map<String, dynamic>? _localRow(SyncTable table, String key, DateTime now) {
    switch (table) {
      case SyncTable.libraryEntries:
        final LibraryEntry? entry = ref.read(libraryProvider)[key];
        if (entry == null) return null;
        return libraryRowFromEntry(key, entry, now);
      case SyncTable.readingProgress:
        final ReaderProgress? progress = ref.read(readerProgressProvider)[key];
        final Set<double> chapters =
            ref.read(readChaptersProvider)[key] ?? const <double>{};
        if (progress == null && chapters.isEmpty) return null;
        return progressRowFromLocal(
          key: key,
          progress: progress,
          readChapters: chapters,
          clientUpdatedAt: now,
        );
      case SyncTable.bookmarks:
        final Bookmark? bookmark = ref
            .read(bookmarksProvider)
            .where((Bookmark item) => item.id == key)
            .firstOrNull;
        if (bookmark == null) return null;
        return bookmarkRowFromBookmark(bookmark, now);
      case SyncTable.readingHistory:
        final ReadingHistoryItem? item = ref
            .read(readingHistoryProvider)
            .where((ReadingHistoryItem entry) => entry.id == key)
            .firstOrNull;
        if (item == null) return null;
        return historyRowFromItem(item, now);
      case SyncTable.readingStatsDaily:
        final DailyReadingStats? stats = ref.read(readingStatsProvider)[key];
        if (stats == null) return null;
        return statsRowFromDay(key, stats, now);
      case SyncTable.userSettings:
        final AppSettings settings = ref.read(settingsProvider);
        return settingsRowFromPayload(settingsToSyncPayload(settings), now);
    }
  }

  void _enqueue(
    SyncTable table,
    String key,
    String operation,
    Map<String, dynamic> payload,
    DateTime timestamp, {
    bool persist = true,
  }) {
    final SyncOutboxItem item = SyncOutboxItem(
      table: table,
      key: key,
      operation: operation,
      payload: payload,
      clientUpdatedAt: timestamp,
      attempts: 0,
      createdAt: DateTime.now().toUtc(),
    );
    _outbox = <SyncOutboxItem>[
      for (final SyncOutboxItem existing in _outbox)
        if (existing.id != item.id) existing,
      item,
    ];
    _meta.stamps['${table.tableName}::$key'] =
        timestamp.toUtc().toIso8601String();
    if (persist) {
      unawaited(_store.writeOutbox(_outbox));
      unawaited(_store.writeMeta(_meta));
      _emit(pendingCount: _outbox.length);
    }
  }

  DateTime? _stampOf(SyncTable table, String key) {
    return parseSyncTime(_meta.stamps['${table.tableName}::$key']);
  }

  void _setStamp(SyncTable table, String key, DateTime? time) {
    if (time == null) return;
    final String mapKey = '${table.tableName}::$key';
    final DateTime? current = parseSyncTime(_meta.stamps[mapKey]);
    if (current == null || time.isAfter(current)) {
      _meta.stamps[mapKey] = time.toUtc().toIso8601String();
    }
  }

  DateTime _nextTimestamp() {
    DateTime candidate = DateTime.now().toUtc().add(
      Duration(milliseconds: _clockOffsetMs),
    );
    final DateTime floor = _latestKnownTime();
    if (!candidate.isAfter(floor)) {
      candidate = floor.add(const Duration(microseconds: 1));
    }
    if (!candidate.isAfter(_lastIssuedAt)) {
      candidate = _lastIssuedAt.add(const Duration(microseconds: 1));
    }
    _lastIssuedAt = candidate;
    return candidate;
  }

  /// Newest timestamp already known locally (pulled rows and pending rows).
  /// New local rows must be newer so the next pull returns them on all devices.
  DateTime _latestKnownTime() {
    DateTime latest = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    for (final String value in _meta.stamps.values) {
      final DateTime? time = parseSyncTime(value);
      if (time != null && time.isAfter(latest)) latest = time;
    }
    for (final String value in _meta.cursors.values) {
      final DateTime? time = parseSyncTime(value);
      if (time != null && time.isAfter(latest)) latest = time;
    }
    return latest;
  }

  // --------------------------------------------------------- initial choice

  bool _localHasAccountData() {
    if (ref.read(libraryProvider).isNotEmpty) return true;
    if (ref.read(readChaptersProvider).isNotEmpty) return true;
    if (ref.read(readerProgressProvider).isNotEmpty) return true;
    if (ref.read(bookmarksProvider).isNotEmpty) return true;
    if (ref.read(readingHistoryProvider).isNotEmpty) return true;
    if (ref.read(readingStatsProvider).isNotEmpty) return true;
    return false;
  }

  Future<bool> _cloudHasData(SyncRemoteApi api) async {
    final DateTime epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    for (final SyncTable table in SyncTable.values) {
      final SyncPullPage page = await api.pullChanges(
        table: table,
        since: epoch,
        limit: 1,
      );
      if (page.rows.isNotEmpty) return true;
    }
    return false;
  }

  Future<void> _ensureInitialized() async {
    if (_initialized || _initializing || _uid == null || _api == null) return;
    if (state.conflict != null) return;
    _initializing = true;
    final int generation = _generation;
    try {
      final bool localHas = _localHasAccountData();
      final String? lastUser = _meta.lastUserId;
      if (lastUser != null && lastUser != _uid && localHas) {
        _initializing = false;
        _emit(conflict: const SyncConflict(kind: SyncConflictKind.differentAccount));
        return;
      }
      if (lastUser == _uid && lastUser != null) {
        // Same account again on this device: normal incremental sync.
        _initialized = true;
        _initializing = false;
        _emit();
        if (_syncEnabled) unawaited(_runCycle());
        return;
      }
      final bool cloudHas = await _cloudHasData(_api!);
      if (_disposed || generation != _generation) {
        _initializing = false;
        return;
      }
      if (localHas && cloudHas) {
        _initializing = false;
        _emit(conflict: const SyncConflict(kind: SyncConflictKind.firstLogin));
        return;
      }
      if (localHas && !cloudHas) {
        _enqueueAllLocal(persist: false);
        _meta.lastUserId = _uid;
        _meta.cursors.clear();
        await _store.writeOutbox(_outbox);
        await _store.writeMeta(_meta);
      } else if (!localHas && cloudHas) {
        _meta.lastUserId = _uid;
        _meta.cursors.clear();
        await _store.writeMeta(_meta);
      } else {
        _meta.lastUserId = _uid;
        await _store.writeMeta(_meta);
      }
      _initialized = true;
      _initializing = false;
      _emit(pendingCount: _outbox.length);
      if (_syncEnabled) unawaited(_runCycle(force: true));
    } on SyncAuthException {
      _initializing = false;
      _handleReauth();
    } on SyncOfflineException {
      _initializing = false;
      _emit(offline: true);
    } on Object {
      _initializing = false;
      _scheduleRetry(const Duration(seconds: 30));
    }
  }

  Future<void> resolveConflict(SyncChoice choice) async {
    final SyncConflict? conflict = state.conflict;
    if (conflict == null || _uid == null || _api == null || state.busy) return;
    _emit(clearConflict: true, busy: true);
    final int generation = _generation;
    try {
      final SyncRemoteApi api = _api!;
      final String uid = _uid!;
      if (choice == SyncChoice.deviceOnly) {
        await api.clearAll();
        if (generation != _generation) return;
        _outbox.clear();
        await _store.writeOutbox(_outbox);
        _meta.stamps.clear();
        _meta.cursors.clear();
        _enqueueAllLocal(persist: false);
      } else if (choice == SyncChoice.accountOnly) {
        _outbox.clear();
        await _store.writeOutbox(_outbox);
        _meta.stamps.clear();
        _meta.cursors.clear();
        _clearLocalAccountData(resetSettings: true);
      } else {
        _meta.cursors.clear();
        _enqueueAllLocal(persist: false);
      }
      _meta.lastUserId = uid;
      _initialized = true;
      await _store.writeOutbox(_outbox);
      await _store.writeMeta(_meta);
      _emit(busy: false, pendingCount: _outbox.length);
      if (_syncEnabled) unawaited(_runCycle(force: true));
    } on SyncAuthException {
      _emit(busy: false, conflict: conflict);
      _handleReauth();
    } on SyncOfflineException {
      _emit(busy: false, conflict: conflict, offline: true);
    } on Object {
      _emit(busy: false, conflict: conflict);
    }
  }

  void _enqueueAllLocal({required bool persist}) {
    final Map<String, LibraryEntry> library = ref.read(libraryProvider);
    for (final MapEntry<String, LibraryEntry> entry in library.entries) {
      final DateTime stamp = _nextTimestamp();
      _enqueue(
        SyncTable.libraryEntries,
        entry.key,
        'upsert',
        libraryRowFromEntry(entry.key, entry.value, stamp),
        stamp,
        persist: false,
      );
    }
    final Map<String, ReaderProgress> progress = ref.read(readerProgressProvider);
    final Map<String, Set<double>> chapters = ref.read(readChaptersProvider);
    final Set<String> workKeys = <String>{
      ...progress.keys,
      ...chapters.keys,
    };
    for (final String key in workKeys) {
      final DateTime stamp = _nextTimestamp();
      _enqueue(
        SyncTable.readingProgress,
        key,
        'upsert',
        progressRowFromLocal(
          key: key,
          progress: progress[key],
          readChapters: chapters[key] ?? const <double>{},
          clientUpdatedAt: stamp,
        ),
        stamp,
        persist: false,
      );
    }
    for (final Bookmark bookmark in ref.read(bookmarksProvider)) {
      final DateTime stamp = _nextTimestamp();
      _enqueue(
        SyncTable.bookmarks,
        bookmark.id,
        'upsert',
        bookmarkRowFromBookmark(bookmark, stamp),
        stamp,
        persist: false,
      );
    }
    for (final ReadingHistoryItem item in ref.read(readingHistoryProvider)) {
      final DateTime stamp = _nextTimestamp();
      _enqueue(
        SyncTable.readingHistory,
        item.id,
        'upsert',
        historyRowFromItem(item, stamp),
        stamp,
        persist: false,
      );
    }
    for (final MapEntry<String, DailyReadingStats> entry
        in ref.read(readingStatsProvider).entries) {
      final DateTime stamp = _nextTimestamp();
      _enqueue(
        SyncTable.readingStatsDaily,
        entry.key,
        'upsert',
        statsRowFromDay(entry.key, entry.value, stamp),
        stamp,
        persist: false,
      );
    }
    final DateTime settingsStamp = _nextTimestamp();
    _enqueue(
      SyncTable.userSettings,
      'me',
      'upsert',
      settingsRowFromPayload(
        settingsToSyncPayload(ref.read(settingsProvider)),
        settingsStamp,
      ),
      settingsStamp,
      persist: false,
    );
    if (persist) {
      unawaited(_store.writeOutbox(_outbox));
      unawaited(_store.writeMeta(_meta));
      _emit(pendingCount: _outbox.length);
    }
  }

  // -------------------------------------------------------------- sync loop

  void _scheduleDebouncedSync() {
    if (_uid == null || !_syncEnabled || state.needsReauth) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 5), () {
      unawaited(_runCycle());
    });
  }

  void _scheduleSync({bool force = false}) {
    if (_uid == null || _api == null || !_syncEnabled || state.needsReauth) {
      return;
    }
    if (force) {
      unawaited(_runCycle(force: true));
      return;
    }
    final DateTime now = DateTime.now();
    final DateTime? last = _lastAttemptAt;
    if (last == null || now.difference(last) >= const Duration(minutes: 2)) {
      unawaited(_runCycle());
      return;
    }
    _intervalTimer?.cancel();
    final Duration wait = const Duration(minutes: 2) - now.difference(last);
    _intervalTimer = Timer(wait, () => unawaited(_runCycle()));
  }

  void _scheduleRetry(Duration delay) {
    if (_disposed || _uid == null || !_syncEnabled) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () => unawaited(_runCycle()));
  }

  void _scheduleDeferred() {
    _scheduleRetry(const Duration(minutes: 2));
  }

  /// Manual sync from the settings button.
  Future<void> syncNow() async {
    if (_uid == null || _api == null) return;
    if (state.busy) return;
    if (!_syncEnabled) return;
    state = state.copyWith(needsReauth: false);
    await _runCycle(force: true);
  }

  /// Full resync: flush pending rows first, then pull every table from zero.
  Future<void> resyncAll() async {
    if (_uid == null || _api == null || !_syncEnabled || state.busy) return;
    await _runCycle(full: true, force: true);
  }

  Future<void> _runCycle({bool full = false, bool force = false}) async {
    if (_disposed || _uid == null || _api == null) return;
    if (!_syncEnabled) {
      _emit(syncing: false);
      return;
    }
    if (state.needsReauth && !force) return;
    if (_syncing) {
      _rerun = true;
      return;
    }
    if (!_online) {
      _emit(offline: true, pendingCount: _outbox.length);
      return;
    }
    _syncing = true;
    _rerun = false;
    final int generation = _generation;
    _emit(syncing: true, offline: false);
    int attempt = 0;
    try {
      while (true) {
        if (_disposed || generation != _generation || _uid == null) break;
        try {
          if (!_clockSynced) {
            final DateTime serverTime = await _api!.serverNow();
            _clockOffsetMs = serverTime
                .difference(DateTime.now().toUtc())
                .inMilliseconds;
            _clockSynced = true;
          }
          if (!_initialized) {
            await _ensureInitialized();
            if (!_initialized || state.conflict != null) break;
          }
          if (full) {
            _meta.cursors.clear();
            await _store.writeMeta(_meta);
          }
          await _flushOutbox();
          await _pullAll();
          await _maybeCleanup();
          if (generation != _generation) break;
          _meta.lastSyncedAt = DateTime.now().toUtc();
          await _store.writeMeta(_meta);
          _lastAttemptAt = DateTime.now();
          _healStamps();
          bool announce = false;
          if (!_firstSyncAnnounced) {
            _firstSyncAnnounced = true;
            announce = true;
          }
          _emit(
            syncing: false,
            offline: false,
            needsReauth: false,
            lastSyncedAt: _meta.lastSyncedAt,
            pendingCount: _outbox.length,
            firstSyncToastTick: announce
                ? state.firstSyncToastTick + 1
                : state.firstSyncToastTick,
          );
          break;
        } on SyncAuthException {
          if (generation != _generation) break;
          _handleReauth();
          break;
        } on SyncOfflineException {
          if (generation != _generation) break;
          _lastAttemptAt = DateTime.now();
          _emit(syncing: false, offline: true, pendingCount: _outbox.length);
          break;
        } on Object {
          if (generation != _generation) break;
          attempt++;
          if (attempt >= 5) {
            _lastAttemptAt = DateTime.now();
            _emit(syncing: false, pendingCount: _outbox.length);
            _scheduleDeferred();
            break;
          }
          final int seconds = switch (attempt) {
            1 => 2,
            2 => 8,
            _ => 30,
          };
          await Future<void>.delayed(Duration(seconds: seconds));
        }
      }
    } finally {
      _syncing = false;
      if (!_disposed && generation == _generation) {
        _emit(syncing: false, pendingCount: _outbox.length);
        if (_rerun) {
          _rerun = false;
          unawaited(_runCycle());
        }
      }
    }
  }

  void _handleReauth() {
    final bool already = state.needsReauth;
    _emit(
      syncing: false,
      needsReauth: true,
      pendingCount: _outbox.length,
      reauthToastTick:
          already ? state.reauthToastTick : state.reauthToastTick + 1,
    );
  }

  Future<void> _flushOutbox() async {
    while (_outbox.isNotEmpty) {
      final SyncTable table = _outbox.first.table;
      final List<SyncOutboxItem> batch = <SyncOutboxItem>[];
      for (final SyncOutboxItem item in _outbox) {
        if (item.table == table && batch.length < 100) batch.add(item);
      }
      if (batch.isEmpty) break;
      try {
        await _api!.upsert(
          table,
          <Map<String, dynamic>>[
            for (final SyncOutboxItem item in batch) item.payload,
          ],
        );
      } on Object {
        final Set<String> failed = <String>{
          for (final SyncOutboxItem item in batch) item.id,
        };
        _outbox = <SyncOutboxItem>[
          for (final SyncOutboxItem item in _outbox)
            failed.contains(item.id)
                ? item.copyWith(attempts: item.attempts + 1)
                : item,
        ];
        await _store.writeOutbox(_outbox);
        rethrow;
      }
      final Set<String> done = <String>{
        for (final SyncOutboxItem item in batch) item.id,
      };
      _outbox = <SyncOutboxItem>[
        for (final SyncOutboxItem item in _outbox)
          if (!done.contains(item.id)) item,
      ];
      await _store.writeOutbox(_outbox);
      if (!_disposed) _emit(pendingCount: _outbox.length);
    }
  }

  Future<void> _pullAll() async {
    for (final SyncTable table in SyncTable.values) {
      if (_disposed) return;
      bool more = true;
      while (more) {
        final DateTime? since = parseSyncTime(_meta.cursors[table.tableName]);
        final SyncPullPage page = await _api!.pullChanges(
          table: table,
          since: since,
          limit: 200,
        );
        if (page.rows.isNotEmpty) {
          _applyRows(table, page.rows);
          await Future<void>.delayed(Duration.zero);
        }
        final String? previous = _meta.cursors[table.tableName];
        if (page.cursor.isNotEmpty) {
          _meta.cursors[table.tableName] = page.cursor;
        }
        await _store.writeMeta(_meta);
        more = page.rows.length >= 200 && page.cursor != previous;
      }
    }
  }

  Future<void> _maybeCleanup() async {
    final DateTime now = DateTime.now();
    if (_lastCleanupAt != null &&
        now.difference(_lastCleanupAt!) < const Duration(hours: 24)) {
      return;
    }
    _lastCleanupAt = now;
    try {
      await _api!.cleanupTombstones();
    } on Object {
      // Cleanup is best effort and never blocks a sync.
    }
  }

  // ------------------------------------------------------------ pull apply

  bool _isPending(SyncTable table, String key) {
    for (final SyncOutboxItem item in _outbox) {
      if (item.table == table && item.key == key) return true;
    }
    return false;
  }

  void _dropPending(SyncTable table, String key) {
    final String id = '${table.tableName}::$key';
    _outbox = <SyncOutboxItem>[
      for (final SyncOutboxItem item in _outbox)
        if (item.id != id) item,
    ];
  }

  void _updatePendingPayload(
    SyncTable table,
    String key,
    Map<String, dynamic> payload,
    DateTime timestamp,
  ) {
    final String id = '${table.tableName}::$key';
    _outbox = <SyncOutboxItem>[
      for (final SyncOutboxItem item in _outbox)
        if (item.id == id)
          SyncOutboxItem(
            table: table,
            key: key,
            operation: 'upsert',
            payload: payload,
            clientUpdatedAt: timestamp,
            attempts: item.attempts,
            createdAt: item.createdAt,
          )
        else
          item,
    ];
  }

  void _applyRows(SyncTable table, List<Map<String, dynamic>> rows) {
    switch (table) {
      case SyncTable.libraryEntries:
        _applyLibraryRows(rows);
      case SyncTable.readingProgress:
        _applyProgressRows(rows);
      case SyncTable.bookmarks:
        _applyBookmarkRows(rows);
      case SyncTable.readingHistory:
        _applyHistoryRows(rows);
      case SyncTable.readingStatsDaily:
        _applyStatsRows(rows);
      case SyncTable.userSettings:
        _applySettingsRows(rows);
    }
    unawaited(_store.writeOutbox(_outbox));
    unawaited(_store.writeMeta(_meta));
    if (!_disposed) _emit(pendingCount: _outbox.length);
  }

  void _applyLibraryRows(List<Map<String, dynamic>> rows) {
    final Map<String, LibraryEntry> local =
        Map<String, LibraryEntry>.from(ref.read(libraryProvider));
    bool changed = false;
    bool outboxChanged = false;
    for (final Map<String, dynamic> row in rows) {
      final String key = workKeyFromRow(row);
      if (key.isEmpty) continue;
      final bool pending = _isPending(SyncTable.libraryEntries, key);
      final LibraryEntry? current = local[key];
      final DateTime? stamp = _stampOf(SyncTable.libraryEntries, key);
      final Map<String, dynamic>? localRow = current == null
          ? null
          : libraryRowFromEntry(key, current, stamp ?? current.addedAt.toUtc());
      if (pending &&
          localRow != null &&
          !shouldApplyRemote(local: localRow, remote: row, localPending: true)) {
        continue;
      }
      final Map<String, dynamic>? merged =
          mergeLatestWins(local: localRow, remote: row);
      if (merged == null) continue;
      if (pending) {
        _dropPending(SyncTable.libraryEntries, key);
        outboxChanged = true;
      }
      if (isDeletedRow(merged)) {
        if (local.remove(key) != null) changed = true;
      } else {
        final LibraryEntry entry = libraryEntryFromRow(merged);
        local[key] = entry;
        changed = true;
      }
      _setStamp(
        SyncTable.libraryEntries,
        key,
        parseSyncTime(merged['client_updated_at']),
      );
    }
    if (changed) {
      ref.read(libraryProvider.notifier).applySyncedAll(local);
    }
    if (outboxChanged) unawaited(_store.writeOutbox(_outbox));
  }

  void _applyProgressRows(List<Map<String, dynamic>> rows) {
    final Map<String, ReaderProgress> progress =
        Map<String, ReaderProgress>.from(ref.read(readerProgressProvider));
    final Map<String, Set<double>> chapters =
        Map<String, Set<double>>.from(ref.read(readChaptersProvider));
    final Map<String, ReaderProgress?> progressUpdates =
        <String, ReaderProgress?>{};
    bool outboxChanged = false;
    for (final Map<String, dynamic> row in rows) {
      final String key = workKeyFromRow(row);
      if (key.isEmpty) continue;
      final bool pending = _isPending(SyncTable.readingProgress, key);
      final ReaderProgress? currentProgress = progress[key];
      final DateTime stamp = _stampOf(SyncTable.readingProgress, key) ??
          currentProgress?.updatedAt.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final Map<String, dynamic> localRow = progressRowFromLocal(
        key: key,
        progress: currentProgress,
        readChapters: chapters[key] ?? const <double>{},
        clientUpdatedAt: stamp,
      );
      final Map<String, dynamic> merged = mergeProgressRows(
        local: localRow,
        remote: row,
      );
      final Set<double> mergedChapters = readChaptersFromRow(merged);
      final Set<double> oldChapters = chapters[key] ?? const <double>{};
      if (mergedChapters.length != oldChapters.length ||
          !mergedChapters.containsAll(oldChapters)) {
        chapters[key] = mergedChapters;
        ref
            .read(readChaptersProvider.notifier)
            .applySyncedChapters(key, mergedChapters);
      }
      final ReaderProgress? mergedProgress = progressFromRow(merged);
      final ReaderProgress? oldProgress = progress[key];
      final bool placeDiffers = mergedProgress == null
          ? oldProgress != null
          : oldProgress == null ||
              oldProgress.chapter != mergedProgress.chapter ||
              oldProgress.page != mergedProgress.page ||
              (oldProgress.progress - mergedProgress.progress).abs() > 0.0001;
      if (placeDiffers) {
        if (mergedProgress == null) {
          progress.remove(key);
        } else {
          progress[key] = mergedProgress;
        }
        progressUpdates[key] = mergedProgress;
      }
      final DateTime? mergedTime = parseSyncTime(merged['client_updated_at']);
      _setStamp(SyncTable.readingProgress, key, mergedTime);
      if (pending && mergedTime != null) {
        _updatePendingPayload(
          SyncTable.readingProgress,
          key,
          merged,
          mergedTime,
        );
        outboxChanged = true;
      }
    }
    if (progressUpdates.isNotEmpty) {
      // Apply each merged place without queueing a new outbox row.
      for (final MapEntry<String, ReaderProgress?> entry
          in progressUpdates.entries) {
        ref
            .read(readerProgressProvider.notifier)
            .applySyncedProgress(entry.key, entry.value);
      }
    }
    if (outboxChanged) unawaited(_store.writeOutbox(_outbox));
  }

  void _applyBookmarkRows(List<Map<String, dynamic>> rows) {
    final Map<String, Bookmark> local = <String, Bookmark>{
      for (final Bookmark item in ref.read(bookmarksProvider)) item.id: item,
    };
    bool changed = false;
    bool outboxChanged = false;
    for (final Map<String, dynamic> row in rows) {
      final String id = row['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final bool pending = _isPending(SyncTable.bookmarks, id);
      final Bookmark? current = local[id];
      final DateTime? stamp = _stampOf(SyncTable.bookmarks, id);
      final Map<String, dynamic>? localRow = current == null
          ? null
          : bookmarkRowFromBookmark(
              current,
              stamp ?? current.clientUpdatedAt,
            );
      if (pending &&
          localRow != null &&
          !shouldApplyRemote(local: localRow, remote: row, localPending: true)) {
        continue;
      }
      final Map<String, dynamic>? merged =
          mergeLatestWins(local: localRow, remote: row);
      if (merged == null) continue;
      if (pending) {
        _dropPending(SyncTable.bookmarks, id);
        outboxChanged = true;
      }
      if (isDeletedRow(merged)) {
        if (local.remove(id) != null) changed = true;
      } else {
        local[id] = bookmarkFromRow(merged);
        changed = true;
      }
      _setStamp(
        SyncTable.bookmarks,
        id,
        parseSyncTime(merged['client_updated_at']),
      );
    }
    if (changed) {
      ref.read(bookmarksProvider.notifier).applySyncedAll(local.values.toList());
    }
    if (outboxChanged) unawaited(_store.writeOutbox(_outbox));
  }

  void _applyHistoryRows(List<Map<String, dynamic>> rows) {
    final Map<String, ReadingHistoryItem> local =
        <String, ReadingHistoryItem>{
          for (final ReadingHistoryItem item in ref.read(readingHistoryProvider))
            item.id: item,
        };
    bool changed = false;
    bool outboxChanged = false;
    for (final Map<String, dynamic> row in rows) {
      final String id = row['id'] as String? ?? '';
      if (id.isEmpty) continue;
      final bool pending = _isPending(SyncTable.readingHistory, id);
      final ReadingHistoryItem? current = local[id];
      final DateTime? stamp = _stampOf(SyncTable.readingHistory, id);
      final Map<String, dynamic>? localRow = current == null
          ? null
          : historyRowFromItem(current, stamp ?? current.clientUpdatedAt);
      if (pending &&
          localRow != null &&
          !shouldApplyRemote(local: localRow, remote: row, localPending: true)) {
        continue;
      }
      final Map<String, dynamic>? merged =
          mergeLatestWins(local: localRow, remote: row);
      if (merged == null) continue;
      if (pending) {
        _dropPending(SyncTable.readingHistory, id);
        outboxChanged = true;
      }
      local[id] = historyItemFromRow(merged);
      changed = true;
      _setStamp(
        SyncTable.readingHistory,
        id,
        parseSyncTime(merged['client_updated_at']),
      );
    }
    if (!changed) {
      if (outboxChanged) unawaited(_store.writeOutbox(_outbox));
      return;
    }
    final List<ReadingHistoryItem> sorted = local.values.toList()
      ..sort(
        (ReadingHistoryItem a, ReadingHistoryItem b) =>
            b.readAt.compareTo(a.readAt),
      );
    final List<ReadingHistoryItem> trimmed = sorted.length > 200
        ? sorted.sublist(0, 200)
        : sorted;
    ref.read(readingHistoryProvider.notifier).applySyncedAll(trimmed);
    if (outboxChanged) unawaited(_store.writeOutbox(_outbox));
  }

  void _applyStatsRows(List<Map<String, dynamic>> rows) {
    final Map<String, DailyReadingStats> incoming =
        <String, DailyReadingStats>{};
    for (final Map<String, dynamic> row in rows) {
      final String day = statsDayFromRow(row);
      if (day.isEmpty) continue;
      final DailyReadingStats remote = statsFromRow(row);
      final DailyReadingStats? current = ref.read(readingStatsProvider)[day];
      final Map<String, dynamic>? localRow = current == null
          ? null
          : <String, dynamic>{
              'day': day,
              'seconds_read': current.secondsRead,
              'chapters_read': current.chaptersRead,
              'client_updated_at': syncTimeText(
                _stampOf(SyncTable.readingStatsDaily, day) ??
                    current.clientUpdatedAt,
              ),
            };
      final Map<String, dynamic> merged = localRow == null
          ? <String, dynamic>{
              'day': day,
              'seconds_read': remote.secondsRead,
              'chapters_read': remote.chaptersRead,
              'client_updated_at': syncTimeText(remote.clientUpdatedAt),
            }
          : mergeStatsRows(local: localRow, remote: <String, dynamic>{
              'day': day,
              'seconds_read': remote.secondsRead,
              'chapters_read': remote.chaptersRead,
              'client_updated_at': syncTimeText(remote.clientUpdatedAt),
            });
      incoming[day] = statsFromRow(merged);
      _setStamp(
        SyncTable.readingStatsDaily,
        day,
        parseSyncTime(merged['client_updated_at']),
      );
    }
    if (incoming.isNotEmpty) {
      ref.read(readingStatsProvider.notifier).applySynced(incoming);
    }
  }

  void _applySettingsRows(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return;
    final Map<String, dynamic> row = rows.last;
    final bool pending = _isPending(SyncTable.userSettings, 'me');
    final AppSettings current = ref.read(settingsProvider);
    final DateTime stamp = _stampOf(SyncTable.userSettings, 'me') ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final Map<String, dynamic> localRow = settingsRowFromPayload(
      settingsToSyncPayload(current),
      stamp,
    );
    if (pending &&
        !shouldApplyRemote(local: localRow, remote: row, localPending: true)) {
      return;
    }
    final Map<String, dynamic>? merged =
        mergeLatestWins(local: localRow, remote: row);
    if (merged == null) return;
    if (pending) _dropPending(SyncTable.userSettings, 'me');
    final Map<String, dynamic> data = settingsPayloadFromRow(merged);
    ref
        .read(settingsProvider.notifier)
        .applySynced(applySyncedSettings(current, data));
    _setStamp(
      SyncTable.userSettings,
      'me',
      parseSyncTime(merged['client_updated_at']),
    );
  }

  void _healStamps() {
    // Local rows that were pushed keep their timestamp for later pulls.
    for (final MapEntry<String, LibraryEntry> entry
        in ref.read(libraryProvider).entries) {
      if (_stampOf(SyncTable.libraryEntries, entry.key) == null) {
        _setStamp(
          SyncTable.libraryEntries,
          entry.key,
          entry.value.addedAt.toUtc(),
        );
      }
    }
    final Map<SyncTable, String> prefixes = <SyncTable, String>{
      SyncTable.libraryEntries: 'library_entries::',
      SyncTable.readingProgress: 'reading_progress::',
      SyncTable.bookmarks: 'bookmarks::',
      SyncTable.readingHistory: 'reading_history::',
      SyncTable.readingStatsDaily: 'reading_stats_daily::',
      SyncTable.userSettings: 'user_settings::',
    };
    for (final SyncTable table in SyncTable.values) {
      final String prefix = prefixes[table]!;
      final Set<String> keys = <String>{
        for (final String stampKey in _meta.stamps.keys)
          if (stampKey.startsWith(prefix))
            stampKey.substring(prefix.length),
      };
      for (final String key in keys) {
        if (_isPending(table, key)) continue;
        if (_localRow(table, key, DateTime.now().toUtc()) == null) {
          _meta.stamps.remove('$prefix$key');
        }
      }
    }
  }

  // ----------------------------------------------------------- local clear

  void _clearLocalAccountData({required bool resetSettings}) {
    ref.read(libraryProvider.notifier).applySyncedAll(<String, LibraryEntry>{});
    ref.read(readChaptersProvider.notifier).applySyncedAll(<String, Set<double>>{});
    ref
        .read(readerProgressProvider.notifier)
        .applySyncedAll(<String, ReaderProgress>{});
    ref.read(bookmarksProvider.notifier).applySyncedAll(<Bookmark>[]);
    ref
        .read(readingHistoryProvider.notifier)
        .applySyncedAll(<ReadingHistoryItem>[]);
    ref
        .read(readingStatsProvider.notifier)
        .replaceAllSynced(<String, DailyReadingStats>{});
    if (resetSettings) {
      final AppSettings current = ref.read(settingsProvider);
      ref
          .read(settingsProvider.notifier)
          .applySynced(resetSyncedSettings(current));
    }
  }

  // ------------------------------------------------------- sign out / delete

  /// Tries to upload pending rows before sign out. Returns rows still pending.
  Future<int> flushBeforeSignOut() async {
    if (_uid == null || _api == null || _outbox.isEmpty || !_online) {
      return _outbox.length;
    }
    try {
      _generation++;
      await _flushOutbox();
    } on Object {
      // The caller warns about rows that could not be uploaded.
    }
    return _outbox.length;
  }

  Future<void> completeSignOut({required bool wipeLocal}) async {
    final String? previousUser = _uid ?? _meta.lastUserId;
    final bool keepLastUser = !wipeLocal && previousUser != null;
    _generation++;
    _debounce?.cancel();
    _retryTimer?.cancel();
    _intervalTimer?.cancel();
    SyncHooks.instance.detach(this);
    _uid = null;
    _activeUid = null;
    _api = null;
    _initialized = false;
    _initializing = false;
    _syncing = false;
    _outbox = <SyncOutboxItem>[];
    await _store.writeOutbox(_outbox);
    final SyncMeta meta = _store.readMeta();
    meta.cursors.clear();
    meta.lastSyncedAt = null;
    if (wipeLocal) {
      meta.stamps.clear();
      meta.lastUserId = null;
      _clearLocalAccountData(resetSettings: true);
    } else {
      meta.lastUserId = keepLastUser ? previousUser : null;
    }
    _meta = meta;
    await _store.writeMeta(meta);
    _syncEnabled = true;
    if (!_disposed) {
      state = SyncUiState(
        pendingCount: 0,
        lastSyncedAt: null,
        enabled: true,
        offline: !_online,
      );
    }
  }

  Future<void> onAccountDeleted() async {
    _generation++;
    _debounce?.cancel();
    _retryTimer?.cancel();
    _intervalTimer?.cancel();
    SyncHooks.instance.detach(this);
    _uid = null;
    _activeUid = null;
    _api = null;
    _initialized = false;
    _initializing = false;
    _syncing = false;
    _outbox = <SyncOutboxItem>[];
    await _store.writeOutbox(_outbox);
    final SyncMeta meta = SyncMeta();
    _meta = meta;
    await _store.writeMeta(meta);
    _syncEnabled = true;
    if (!_disposed) {
      state = SyncUiState(
        pendingCount: 0,
        lastSyncedAt: null,
        enabled: true,
        offline: !_online,
      );
    }
  }

  // -------------------------------------------------------- switch controls

  Future<void> setSyncEnabled(bool enabled, {bool syncNow = true}) async {
    if (_uid == null) return;
    _syncEnabled = enabled;
    await _store.setEnabledFor(_uid!, enabled);
    _emit(enabled: enabled);
    if (!enabled) {
      _debounce?.cancel();
      _retryTimer?.cancel();
      _intervalTimer?.cancel();
      return;
    }
    if (syncNow) unawaited(_runCycle(force: true));
  }

  // ----------------------------------------------------------- export data

  String buildExportJson() {
    final Map<String, Object?> library = <String, Object?>{
      for (final MapEntry<String, LibraryEntry> entry
          in ref.read(libraryProvider).entries)
        entry.key: entry.value.toJson(),
    };
    final Map<String, Object?> progress = <String, Object?>{
      for (final MapEntry<String, ReaderProgress> entry
          in ref.read(readerProgressProvider).entries)
        entry.key: <String, Object?>{
          ...entry.value.toJson(),
          'readChapters': <double>[
            ...(ref.read(readChaptersProvider)[entry.key] ?? const <double>{}),
          ]..sort(),
        },
      for (final MapEntry<String, Set<double>> entry
          in ref.read(readChaptersProvider).entries)
        if (!ref.read(readerProgressProvider).containsKey(entry.key))
          entry.key: <String, Object?>{
            'readChapters': <double>[...entry.value]..sort(),
          },
    };
    final Map<String, Object?> data = <String, Object?>{
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'library': library,
      'readingProgress': progress,
      'bookmarks': <Object?>[
        for (final Bookmark item in ref.read(bookmarksProvider)) item.toJson(),
      ],
      'readingHistory': <Object?>[
        for (final ReadingHistoryItem item in ref.read(readingHistoryProvider))
          item.toJson(),
      ],
      'readingStatsDaily': <String, Object?>{
        for (final MapEntry<String, DailyReadingStats> entry
            in ref.read(readingStatsProvider).entries)
          entry.key: <String, Object?>{
            'secondsRead': entry.value.secondsRead,
            'chaptersRead': entry.value.chaptersRead,
          },
      },
      'settings': settingsToSyncPayload(ref.read(settingsProvider)),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  // ----------------------------------------------------------------- state

  void _emit({
    bool? enabled,
    bool? syncing,
    int? pendingCount,
    DateTime? lastSyncedAt,
    bool? offline,
    bool? needsReauth,
    bool? busy,
    SyncConflict? conflict,
    bool clearConflict = false,
    int? firstSyncToastTick,
    int? reauthToastTick,
  }) {
    if (_disposed) return;
    state = state.copyWith(
      enabled: enabled ?? _syncEnabled,
      syncing: syncing,
      pendingCount: pendingCount,
      lastSyncedAt: lastSyncedAt,
      offline: offline,
      needsReauth: needsReauth,
      busy: busy,
      conflict: conflict,
      clearConflict: clearConflict,
      firstSyncToastTick: firstSyncToastTick,
      reauthToastTick: reauthToastTick,
    );
  }
}

final NotifierProvider<SyncController, SyncUiState> syncControllerProvider =
    NotifierProvider<SyncController, SyncUiState>(SyncController.new);
