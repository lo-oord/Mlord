# Changelog

## Phase 1 — Foundation and cleanup

- Removed unused `extensions-repo.zip` from the repository.
- Added design tokens (`core/tokens/app_tokens.dart`), warning/info semantic colors for all themes, and an expanded text theme.
- Bundled IBM Plex Sans (400/500/600/700) as fallback to IBM Plex Sans Arabic; numeric labels use tabular figures.
- Added one shared `ConnectivityService` (interface type + throttled reachability probe) used by downloads, sync and the offline/online notice.
- Deferred WorkManager init and open stats until after the first frame; added a cold-start metric and an in-memory diagnostics log.
- Tightened analyzer rules (`avoid_print`, `avoid_empty_else`, `avoid_relative_lib_imports`, `prefer_is_empty`, `prefer_is_not_empty`).
- Added `test/core_logic_test.dart`, README, architecture doc and PR template.
