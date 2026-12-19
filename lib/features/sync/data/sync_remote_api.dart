import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/domain/source_ref.dart';
import '../domain/sync_merge.dart';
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

/// Firestore implementation of the sync API. Every user reads and writes only
/// `users/{uid}/<table>/<doc>`; security rules enforce ownership.
class SyncRemoteApi {
  SyncRemoteApi({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  String get _uid {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) throw const SyncAuthException();
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _collection(SyncTable table) {
    return _db.collection('users').doc(_uid).collection(table.tableName);
  }

  Future<T> _withAuth<T>(Future<T> Function() call) async {
    if (_auth.currentUser == null) throw const SyncAuthException();
    try {
      return await call().timeout(const Duration(seconds: 30));
    } on SyncAuthException {
      rethrow;
    } on SyncOfflineException {
      rethrow;
    } on SyncApiException {
      rethrow;
    } on FirebaseAuthException catch (error) {
      throw _mapAuthError(error);
    } on FirebaseException catch (error) {
      final Object mapped = _mapFirebaseError(error);
      if (mapped is SyncAuthException) {
        final bool refreshed = await _tryRefresh();
        if (!refreshed) throw const SyncAuthException();
        try {
          return await call().timeout(const Duration(seconds: 30));
        } on Object catch (retryError) {
          throw _mapAny(retryError);
        }
      }
      throw mapped;
    } on Object catch (error) {
      throw _mapAny(error);
    }
  }

  Future<bool> _tryRefresh() async {
    try {
      final User? user = _auth.currentUser;
      if (user == null) return false;
      await user.getIdToken(true);
      return true;
    } on Object {
      return false;
    }
  }

  Object _mapAuthError(FirebaseAuthException error) {
    if (error.code == 'network-request-failed') {
      return const SyncOfflineException();
    }
    return const SyncAuthException();
  }

  Object _mapFirebaseError(FirebaseException error) {
    final String code = error.code;
    final String text = '${error.code} ${error.message ?? ''}'.toLowerCase();
    if (code == 'unavailable' ||
        code == 'deadline-exceeded' ||
        code == 'aborted' ||
        code == 'cancelled' ||
        code == 'failed-precondition' ||
        text.contains('offline') ||
        text.contains('network') ||
        text.contains('timeout')) {
      return const SyncOfflineException();
    }
    if (code == 'unauthenticated' ||
        text.contains('token') ||
        text.contains('unauthenticated')) {
      return const SyncAuthException();
    }
    return const SyncApiException();
  }

  Object _mapAny(Object error) {
    if (error is SyncAuthException ||
        error is SyncOfflineException ||
        error is SyncApiException) {
      return error;
    }
    if (error is FirebaseException) return _mapFirebaseError(error);
    if (error is FirebaseAuthException) return _mapAuthError(error);
    if (error is SocketException || error is TimeoutException) {
      return const SyncOfflineException();
    }
    final String text = error.toString().toLowerCase();
    if (text.contains('socket') ||
        text.contains('failed host lookup') ||
        text.contains('network') ||
        text.contains('timeout') ||
        text.contains('offline') ||
        text.contains('unavailable')) {
      return const SyncOfflineException();
    }
    return const SyncApiException();
  }

  Future<DateTime> serverNow() {
    return _withAuth<DateTime>(
      () async => DateTime.now().toUtc(),
    );
  }

  String _documentId(SyncTable table, Map<String, dynamic> row) {
    final String key;
    switch (table) {
      case SyncTable.libraryEntries:
      case SyncTable.readingProgress:
        key = mangaKey(
          row['source_id'] as String? ?? '',
          row['manga_id'] as String? ?? '',
        );
      case SyncTable.bookmarks:
      case SyncTable.readingHistory:
        key = row['id'] as String? ?? '';
      case SyncTable.readingStatsDaily:
        key = row['day'] as String? ?? '';
      case SyncTable.userSettings:
        key = 'me';
    }
    return base64Url.encode(utf8.encode(key)).replaceAll('=', '');
  }

  Future<SyncPullPage> pullChanges({
    required SyncTable table,
    required DateTime? since,
    int limit = 200,
  }) {
    return _withAuth<SyncPullPage>(() async {
      final DateTime start =
          since ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final String sinceText = start.toUtc().toIso8601String();
      final QuerySnapshot<Map<String, dynamic>> snap = await _collection(table)
          .where('client_updated_at', isGreaterThan: sinceText)
          .orderBy('client_updated_at')
          .limit(limit)
          .get();
      final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snap.docs)
          <String, dynamic>{...doc.data()},
      ];
      String cursor = sinceText;
      if (rows.isNotEmpty) {
        final String? last = rows.last['client_updated_at'] as String?;
        if (last != null && last.isNotEmpty) cursor = last;
      }
      return SyncPullPage(rows: rows, cursor: cursor);
    });
  }

  Future<int> upsert(SyncTable table, List<Map<String, dynamic>> rows) {
    return _withAuth<int>(() async {
      final CollectionReference<Map<String, dynamic>> collection = _collection(
        table,
      );
      return _db.runTransaction<int>((Transaction transaction) async {
        final List<_PendingWrite> writes = <_PendingWrite>[];
        for (final Map<String, dynamic> row in rows) {
          final DocumentReference<Map<String, dynamic>> ref = collection.doc(
            _documentId(table, row),
          );
          final DocumentSnapshot<Map<String, dynamic>> snapshot =
              await transaction.get(ref);
          final Map<String, dynamic>? merged = _mergeRow(
            table,
            snapshot.data(),
            row,
          );
          if (merged != null) {
            writes.add(_PendingWrite(ref, merged));
          }
        }
        for (final _PendingWrite write in writes) {
          transaction.set(write.ref, write.data);
        }
        return writes.length;
      });
    });
  }

  Map<String, dynamic>? _mergeRow(
    SyncTable table,
    Map<String, dynamic>? existing,
    Map<String, dynamic> incoming,
  ) {
    if (existing == null) return incoming;
    final DateTime incomingTime =
        parseSyncTime(incoming['client_updated_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final DateTime existingTime =
        parseSyncTime(existing['client_updated_at']) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    switch (table) {
      case SyncTable.readingProgress:
        return mergeProgressRows(local: existing, remote: incoming);
      case SyncTable.readingStatsDaily:
        return mergeStatsRows(local: existing, remote: incoming);
      case SyncTable.libraryEntries:
      case SyncTable.bookmarks:
      case SyncTable.readingHistory:
      case SyncTable.userSettings:
        if (incomingTime.isBefore(existingTime)) return null;
        return incoming;
    }
  }

  Future<void> clearAll() {
    return _withAuth<void>(() async {
      for (final SyncTable table in SyncTable.values) {
        final QuerySnapshot<Map<String, dynamic>> snap = await _collection(
          table,
        ).get();
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs = snap.docs;
        for (int i = 0; i < docs.length; i += 400) {
          final WriteBatch batch = _db.batch();
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in docs.skip(i).take(400)) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        }
      }
    });
  }

  Future<int> cleanupTombstones() {
    return _withAuth<int>(() async {
      final DateTime cutoff = DateTime.now()
          .toUtc()
          .subtract(const Duration(days: 60));
      final String cutoffText = cutoff.toIso8601String();
      int removed = 0;
      for (final SyncTable table in <SyncTable>[
        SyncTable.libraryEntries,
        SyncTable.bookmarks,
      ]) {
        final QuerySnapshot<Map<String, dynamic>> snap = await _collection(
          table,
        ).where('deleted_at', isLessThan: cutoffText).get();
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs = snap.docs;
        for (int i = 0; i < docs.length; i += 400) {
          final WriteBatch batch = _db.batch();
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in docs.skip(i).take(400)) {
            batch.delete(doc.reference);
            removed++;
          }
          await batch.commit();
        }
      }
      return removed;
    });
  }
}

class _PendingWrite {
  const _PendingWrite(this.ref, this.data);

  final DocumentReference<Map<String, dynamic>> ref;
  final Map<String, dynamic> data;
}
