import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/features/library/domain/library_section.dart';
import 'package:mlord/features/settings/domain/app_settings.dart';
import 'package:mlord/features/sync/domain/sync_mappers.dart';
import 'package:mlord/features/sync/domain/sync_merge.dart';
import 'package:mlord/features/sync/domain/sync_models.dart';
import 'package:mlord/features/sync/domain/sync_settings.dart';

Map<String, dynamic> libraryRow({
  required String key,
  required String title,
  required String updatedAt,
  String category = 'reading',
  String? deletedAt,
}) {
  return <String, dynamic>{
    'source_id': key.split('|').first,
    'manga_id': key.split('|').last,
    'category': category,
    'snapshot': <String, dynamic>{'title': title, 'coverUrl': 'https://x/$title.jpg'},
    'added_at': '2026-01-01T00:00:00.000Z',
    'client_updated_at': updatedAt,
    'deleted_at': deletedAt,
  };
}

Map<String, dynamic> progressRow({
  required String key,
  required String updatedAt,
  double? chapter,
  int page = 0,
  List<String> read = const <String>[],
}) {
  return <String, dynamic>{
    'source_id': key.split('|').first,
    'manga_id': key.split('|').last,
    'last_chapter_id': chapter == null ? null : chapterIdFromNumber(chapter),
    'last_chapter_number': chapter,
    'last_page': page,
    'scroll_fraction': 0.5,
    'read_chapter_ids': read,
    'client_updated_at': updatedAt,
  };
}

void main() {
  group('two devices offline', () {
    test('newest library edit wins and older rows are kept', () {
      final Map<String, Map<String, dynamic>> local = <String, Map<String, dynamic>>{
        'src|a': libraryRow(key: 'src|a', title: 'A-device1', updatedAt: '2026-01-01T10:00:00.000Z'),
        'src|b': libraryRow(key: 'src|b', title: 'B-device1', updatedAt: '2026-01-01T09:00:00.000Z'),
      };
      final Map<String, Map<String, dynamic>> remote = <String, Map<String, dynamic>>{
        'src|a': libraryRow(key: 'src|a', title: 'A-device2-old', updatedAt: '2026-01-01T08:00:00.000Z'),
        'src|b': libraryRow(key: 'src|b', title: 'B-device2-new', updatedAt: '2026-01-01T12:00:00.000Z'),
        'src|c': libraryRow(key: 'src|c', title: 'C-device2', updatedAt: '2026-01-01T12:00:00.000Z'),
      };
      final Map<String, Map<String, dynamic>> merged = mergeCollections(
        table: SyncTable.libraryEntries,
        local: local,
        remote: remote,
      );
      expect((merged['src|a']!['snapshot'] as Map)['title'], 'A-device1');
      expect((merged['src|b']!['snapshot'] as Map)['title'], 'B-device2-new');
      expect(merged.containsKey('src|c'), isTrue);
      expect(merged.length, 3);
    });

    test('progress keeps newest place and unions read chapters', () {
      final Map<String, dynamic> merged = mergeProgressRows(
        local: progressRow(
          key: 'src|a',
          updatedAt: '2026-01-01T10:00:00.000Z',
          chapter: 12,
          page: 4,
          read: <String>['1', '2', '3', '2.5'],
        ),
        remote: progressRow(
          key: 'src|a',
          updatedAt: '2026-01-01T09:00:00.000Z',
          chapter: 9,
          page: 7,
          read: <String>['1', '2', '4', '10'],
        ),
      );
      expect(merged['last_chapter_id'], '12');
      expect(merged['last_page'], 4);
      expect(merged['read_chapter_ids'], <String>['1', '2', '2.5', '3', '4', '10']);
    });

    test('newer remote place wins while chapters stay unioned', () {
      final Map<String, dynamic> merged = mergeProgressRows(
        local: progressRow(
          key: 'src|a',
          updatedAt: '2026-01-01T08:00:00.000Z',
          chapter: 5,
          page: 2,
          read: <String>['1', '2', '3'],
        ),
        remote: progressRow(
          key: 'src|a',
          updatedAt: '2026-01-01T11:00:00.000Z',
          chapter: 20,
          page: 1,
          read: <String>['1', '18'],
        ),
      );
      expect(merged['last_chapter_id'], '20');
      expect(merged['read_chapter_ids'], <String>['1', '2', '3', '18']);
    });
  });

  group('delete versus edit', () {
    test('newer delete tombstone wins', () {
      final Map<String, dynamic> local = libraryRow(
        key: 'src|a',
        title: 'edited',
        updatedAt: '2026-01-01T10:00:00.000Z',
      );
      final Map<String, dynamic> remote = libraryRow(
        key: 'src|a',
        title: '',
        updatedAt: '2026-01-01T11:00:00.000Z',
        deletedAt: '2026-01-01T11:00:00.000Z',
      );
      final Map<String, dynamic>? merged =
          mergeLatestWins(local: local, remote: remote);
      expect(isDeletedRow(merged), isTrue);
    });

    test('newer edit resurrects an older delete tombstone', () {
      final Map<String, dynamic> local = libraryRow(
        key: 'src|a',
        title: 'edited later',
        updatedAt: '2026-01-01T12:00:00.000Z',
      );
      final Map<String, dynamic> remote = libraryRow(
        key: 'src|a',
        title: '',
        updatedAt: '2026-01-01T11:00:00.000Z',
        deletedAt: '2026-01-01T11:00:00.000Z',
      );
      final Map<String, dynamic>? merged =
          mergeLatestWins(local: local, remote: remote);
      expect(isDeletedRow(merged), isFalse);
      expect((merged!['snapshot'] as Map)['title'], 'edited later');
    });
  });

  group('skewed clock and pending outbox', () {
    test('pending local row is not replaced by an older cloud copy', () {
      final Map<String, dynamic> pending = libraryRow(
        key: 'src|a',
        title: 'local pending',
        updatedAt: '2026-01-01T10:05:00.000Z',
      );
      final Map<String, dynamic> olderRemote = libraryRow(
        key: 'src|a',
        title: 'cloud old',
        updatedAt: '2026-01-01T10:00:00.000Z',
      );
      expect(
        shouldApplyRemote(local: pending, remote: olderRemote, localPending: true),
        isFalse,
      );
      // Two devices with skewed clocks: server-adjusted time decides.
      final Map<String, dynamic> newerRemote = libraryRow(
        key: 'src|a',
        title: 'cloud new',
        updatedAt: '2026-01-01T10:10:00.000Z',
      );
      expect(
        shouldApplyRemote(local: pending, remote: newerRemote, localPending: true),
        isTrue,
      );
    });

    test('stats keep the highest value per day', () {
      final Map<String, dynamic> merged = mergeStatsRows(
        local: <String, dynamic>{
          'day': '2026-01-01',
          'seconds_read': 1200,
          'chapters_read': 4,
          'client_updated_at': '2026-01-01T10:00:00.000Z',
        },
        remote: <String, dynamic>{
          'day': '2026-01-01',
          'seconds_read': 900,
          'chapters_read': 6,
          'client_updated_at': '2026-01-01T11:00:00.000Z',
        },
      );
      expect(merged['seconds_read'], 1200);
      expect(merged['chapters_read'], 6);
    });
  });

  group('initial choices and special cases', () {
    test('guest merge keeps both sides and resolves per table', () {
      final Map<String, Map<String, dynamic>> local = <String, Map<String, dynamic>>{
        'src|a': libraryRow(key: 'src|a', title: 'local', updatedAt: '2026-01-01T10:00:00.000Z'),
      };
      final Map<String, Map<String, dynamic>> remote = <String, Map<String, dynamic>>{
        'src|b': libraryRow(key: 'src|b', title: 'cloud', updatedAt: '2026-01-01T10:00:00.000Z'),
      };
      final Map<String, Map<String, dynamic>> merged = resolveInitialChoice(
        table: SyncTable.libraryEntries,
        choice: SyncChoice.merge,
        local: local,
        remote: remote,
      );
      expect(merged.keys.toSet(), <String>{'src|a', 'src|b'});
      final Map<String, Map<String, dynamic>> accountOnly = resolveInitialChoice(
        table: SyncTable.libraryEntries,
        choice: SyncChoice.accountOnly,
        local: local,
        remote: remote,
      );
      expect(accountOnly.keys.toList(), <String>['src|b']);
      final Map<String, Map<String, dynamic>> deviceOnly = resolveInitialChoice(
        table: SyncTable.libraryEntries,
        choice: SyncChoice.deviceOnly,
        local: local,
        remote: remote,
      );
      expect(deviceOnly.keys.toList(), <String>['src|a']);
    });

    test('interrupted batch replay is idempotent', () {
      final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[
        layoutRow('src|a', 'A', '2026-01-01T10:00:00.000Z'),
        layoutRow('src|b', 'B', '2026-01-01T10:00:00.000Z'),
      ];
      Map<String, Map<String, dynamic>> applied = <String, Map<String, dynamic>>{};
      for (final Map<String, dynamic> row in rows) {
        applied = mergeCollections(
          table: SyncTable.libraryEntries,
          local: applied,
          remote: <String, Map<String, dynamic>>{
            '${row['source_id']}|${row['manga_id']}': row,
          },
        );
      }
      final Map<String, Map<String, dynamic>> replayed = mergeCollections(
        table: SyncTable.libraryEntries,
        local: applied,
        remote: <String, Map<String, dynamic>>{
          for (final Map<String, dynamic> row in rows)
            '${row['source_id']}|${row['manga_id']}': row,
        },
      );
      expect(replayed.length, 2);
      expect(replayed.keys, applied.keys);
    });

    test('1000 library items merge without loss', () {
      final Map<String, Map<String, dynamic>> local = <String, Map<String, dynamic>>{
        for (int i = 0; i < 500; i++)
          'src|local$i': libraryRow(
            key: 'src|local$i',
            title: 'local $i',
            updatedAt: '2026-01-01T10:00:00.000Z',
          ),
      };
      final Map<String, Map<String, dynamic>> remote = <String, Map<String, dynamic>>{
        for (int i = 0; i < 500; i++)
          'src|remote$i': libraryRow(
            key: 'src|remote$i',
            title: 'remote $i',
            updatedAt: '2026-01-01T10:00:00.000Z',
          ),
      };
      final Map<String, Map<String, dynamic>> merged = mergeCollections(
        table: SyncTable.libraryEntries,
        local: local,
        remote: remote,
      );
      expect(merged.length, 1000);
    });

    test('missing source snapshot keeps title and cover without local source', () {
      final Map<String, dynamic> row = <String, dynamic>{
        'source_id': 'removed_source',
        'manga_id': 'm1',
        'category': 'soon',
        'snapshot': <String, dynamic>{
          'title': 'Work',
          'coverUrl': 'https://cdn/x.jpg',
          'genres': <String>['Action'],
          'status': 'ongoing',
          'releaseYear': 2024,
          'rating': 8.5,
          'latestChapter': 12.5,
          'chapterCount': 20,
        },
        'added_at': '2026-01-01T00:00:00.000Z',
        'client_updated_at': '2026-01-01T00:00:00.000Z',
        'deleted_at': null,
      };
      final libraryEntry = libraryEntryFromRow(row);
      expect(libraryEntry.title, 'Work');
      expect(libraryEntry.coverUrl, 'https://cdn/x.jpg');
      expect(libraryEntry.section, LibrarySection.planned);
      expect(libraryEntry.sourceId, 'removed_source');
      expect(workKeyFromRow(row), 'removed_source|m1');
    });

    test('history trim keeps newest 200 rows', () {
      final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[
        for (int i = 0; i < 240; i++)
          <String, dynamic>{
            'id': 'id$i',
            'read_at': DateTime.utc(2026, 1, 1).add(Duration(minutes: i)).toIso8601String(),
            'client_updated_at': DateTime.utc(2026, 1, 1).add(Duration(minutes: i)).toIso8601String(),
          },
      ];
      final List<Map<String, dynamic>> trimmed = trimHistoryRows(rows);
      expect(trimmed.length, 200);
      expect(trimmed.first['id'], 'id239');
      expect(trimmed.last['id'], 'id40');
    });

    test('settings sync allowlist excludes device-only fields', () {
      final AppSettings current = AppSettings.defaults.copyWith(
        theme: AppThemeChoice.dark,
        fontSize: AppFontSize.large,
        readerVolumeKeys: true,
        readerKeepAwake: false,
        activeSourceId: 'local_source',
        wifiOnlyImages: false,
      );
      final Map<String, dynamic> payload = settingsToSyncPayload(current);
      expect(payload.containsKey('theme'), isTrue);
      expect(payload.containsKey('readerVolumeKeys'), isTrue);
      expect(payload.containsKey('readerKeepAwake'), isFalse);
      expect(payload.containsKey('activeSourceId'), isFalse);
      expect(payload.containsKey('wifiOnlyImages'), isFalse);
      expect(syncedSettingsChanged(current, current), isFalse);

      final AppSettings applied = applySyncedSettings(
        current,
        <String, dynamic>{
          'theme': 'light',
          'fontSize': 'small',
          'languageCode': 'en',
          'readerVolumeKeys': false,
        },
      );
      expect(applied.theme, AppThemeChoice.light);
      expect(applied.fontSize, AppFontSize.small);
      expect(applied.readerVolumeKeys, isFalse);
      // Device-only prefs stay as they were on this device.
      expect(applied.readerKeepAwake, current.readerKeepAwake);
      expect(applied.activeSourceId, 'local_source');
      expect(applied.wifiOnlyImages, false);
    });

    test('outbox item survives JSON round trip', () {
      final SyncOutboxItem item = SyncOutboxItem(
        table: SyncTable.libraryEntries,
        key: 'src|a',
        operation: 'delete',
        payload: libraryRow(
          key: 'src|a',
          title: '',
          updatedAt: '2026-01-01T10:00:00.000Z',
          deletedAt: '2026-01-01T10:00:00.000Z',
        ),
        clientUpdatedAt: DateTime.utc(2026, 1, 1, 10),
        attempts: 2,
        createdAt: DateTime.utc(2026, 1, 1, 9),
      );
      final SyncOutboxItem back = SyncOutboxItem.fromJson(item.toJson());
      expect(back.id, item.id);
      expect(back.operation, 'delete');
      expect(back.attempts, 2);
      expect(back.payload['deleted_at'], '2026-01-01T10:00:00.000Z');
    });
  });
}

Map<String, dynamic> layoutRow(String key, String title, String updatedAt) {
  return libraryRow(key: key, title: title, updatedAt: updatedAt);
}
