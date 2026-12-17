import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_models.dart';

class SyncAuthException implements Exception {
  const SyncAuthException();
}

class SyncOfflineException implements Exception {
  const SyncOfflineException();
}

class SyncApiException implements Exception {
  const SyncApiException();
}

/// Thin wrapper around the sync RPCs. All calls use the signed-in session and
/// never a service key.
class SyncRemoteApi {
  SyncRemoteApi(this._client);

  final SupabaseClient _client;

  Future<T> _withAuth<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PostgrestException catch (error) {
      if (_isAuthError(error)) {
        final bool refreshed = await _tryRefresh();
        if (!refreshed) throw const SyncAuthException();
        try {
          return await call();
        } on PostgrestException catch (retryError) {
          if (_isAuthError(retryError)) throw const SyncAuthException();
          throw _mapPostgrest(retryError);
        }
      }
      throw _mapPostgrest(error);
    } on AuthException {
      final bool refreshed = await _tryRefresh();
      if (!refreshed) throw const SyncAuthException();
      try {
        return await call();
      } on Object catch (error) {
        throw _mapError(error);
      }
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  bool _isAuthError(PostgrestException error) {
    final String code = error.code ?? '';
    final String message = error.message.toLowerCase();
    return code == 'PGRST301' ||
        code == 'PGRST302' ||
        code == 'PGRST303' ||
        code == '401' ||
        message.contains('jwt') ||
        message.contains('not_authenticated') ||
        message.contains('unauthorized') ||
        message.contains('token is expired');
  }

  Future<bool> _tryRefresh() async {
    try {
      final AuthResponse response = await _client.auth.refreshSession();
      return response.session != null;
    } on Object {
      return false;
    }
  }

  Object _mapPostgrest(PostgrestException error) {
    if (error.code == 'PGRST301' ||
        error.code == 'PGRST303' ||
        error.code == '401') {
      throw const SyncAuthException();
    }
    final String text = '${error.message} ${error.details ?? ''}'.toLowerCase();
    if (text.contains('socket') ||
        text.contains('timeout') ||
        text.contains('connection') ||
        text.contains('network')) {
      return const SyncOfflineException();
    }
    return const SyncApiException();
  }

  Object _mapError(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return const SyncOfflineException();
    }
    final String text = error.toString().toLowerCase();
    if (text.contains('socket') ||
        text.contains('failed host lookup') ||
        text.contains('network') ||
        text.contains('timeout')) {
      return const SyncOfflineException();
    }
    if (text.contains('jwt') || text.contains('unauthorized')) {
      return const SyncAuthException();
    }
    return const SyncApiException();
  }

  Future<DateTime> serverNow() {
    return _withAuth<DateTime>(() async {
      final dynamic data = await _client
          .rpc('server_now')
          .timeout(const Duration(seconds: 20));
      final DateTime? parsed = data is String ? DateTime.tryParse(data) : null;
      if (parsed == null) throw const SyncApiException();
      return parsed.toUtc();
    });
  }

  Future<SyncPullPage> pullChanges({
    required SyncTable table,
    required DateTime? since,
    int limit = 200,
  }) {
    return _withAuth<SyncPullPage>(() async {
      final dynamic data = await _client
          .rpc(
            'pull_changes',
            params: <String, dynamic>{
              'p_table': table.tableName,
              'p_since': (since ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
                  .toUtc()
                  .toIso8601String(),
              'p_limit': limit,
            },
          )
          .timeout(const Duration(seconds: 25));
      if (data is! Map) throw const SyncApiException();
      final Map<String, dynamic> map = data.cast<String, dynamic>();
      final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[
        for (final Object? item in (map['rows'] as List<dynamic>? ?? const <dynamic>[]))
          if (item is Map) item.cast<String, dynamic>(),
      ];
      final String cursor = map['cursor'] is String
          ? map['cursor'] as String
          : (since ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true))
              .toUtc()
              .toIso8601String();
      return SyncPullPage(rows: rows, cursor: cursor);
    });
  }

  Future<int> upsert(SyncTable table, List<Map<String, dynamic>> rows) {
    return _withAuth<int>(() async {
      final dynamic data = await _client
          .rpc(
            table.upsertRpc,
            params: <String, dynamic>{'p_rows': rows},
          )
          .timeout(const Duration(seconds: 30));
      if (data is num) return data.toInt();
      return rows.length;
    });
  }

  Future<void> clearAll() {
    return _withAuth<void>(() async {
      await _client.rpc('sync_clear_all').timeout(const Duration(seconds: 30));
    });
  }

  Future<int> cleanupTombstones() {
    return _withAuth<int>(() async {
      final dynamic data = await _client
          .rpc('sync_cleanup_tombstones')
          .timeout(const Duration(seconds: 20));
      return data is num ? data.toInt() : 0;
    });
  }
}
