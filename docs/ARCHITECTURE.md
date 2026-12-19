# Mlord Architecture

## Layers

```
presentation  ->  application  ->  domain  <-  data
     (UI)          (Riverpod)      (pure)      (I/O)
```

- `presentation` never talks to storage or network directly. It watches providers.
- `application` holds Riverpod notifiers and use-case logic.
- `domain` holds plain models and repository interfaces. No Flutter imports unless a type needs it.
- `data` implements repositories on top of SharedPreferences, SQLite, HTTP or Firebase.
- `core` holds everything shared: theme, tokens, router, network, widgets, diagnostics, services.

Each feature only depends on `core` and its own layers. Shared widgets and formatting live in `core/widgets` and `core/utils`.

## Startup flow

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. Read `SharedPreferences` once (theme, language, font size).
3. Initialize Firebase; on failure the app continues as guest.
4. Open the download SQLite store (needed by the first screens).
5. `runApp`.
6. After the first frame: record open stats, initialize WorkManager, log `first_frame_ms` to the diagnostics log.

## Data flow

- Sources implement `MangaSource` and register in `SourceRegistry`. Work keys are `sourceId|mangaId`.
- Local data (library, progress, bookmarks, history, stats, settings) is stored via SharedPreferences-backed repositories.
- Sync is offline-first: local change -> outbox row with client timestamp -> Firestore `users/{uid}/<table>/<doc>` -> merge (latest wins, union of read chapters, tombstones for deletes). Downloads, image cache and device-only settings are never synced.
- Account data: `users/{uid}` plus public username reservations in `usernames/{usernameLower}`. Security rules live in `firebase/firestore.rules`.
- Downloads use SQLite plus the system downloader plugin; they keep working without network and follow the shared connectivity state (Wi-Fi only and pause while offline).

## Connectivity

`ConnectivityService` in `core/services` is the single source:
- interface type from `connectivity_plus`,
- a small throttled probe to a neutral endpoint to tell online from weak,
- events: network change, app resume, explicit failure report.
Consumers (downloads, sync, offline notice) listen to `connectivityProvider`.

## Design system

- `core/tokens/app_tokens.dart`: spacing, radius, borders, icon sizes, opacity, durations, curves, elevation, touch targets.
- `core/theme`: color schemes for dark, AMOLED and light; `AppSemanticColors` ThemeExtension (success, warning, info); `AppTextStyles` built on bundled IBM Plex Sans Arabic with IBM Plex Sans fallback and tabular figures.
- Numbers in the UI are always Latin digits.

## Error handling and diagnostics

- `AppDiagnostics` keeps the last 60 technical entries in memory. Never store emails, tokens or user content.
- `StartupTrace` records the cold start until the first frame.
- Domain failures (`AuthFailure`, `SourceException`, sync exceptions) are mapped to short localized messages.

## Decisions

- Feature-first layout kept from the first release; `features/account` hosts the auth screens.
- No Firebase Storage or Cloud Functions: avatars are small data URLs in the user document; account deletion runs on the client.
- Downloads and image cache stay device-local.
