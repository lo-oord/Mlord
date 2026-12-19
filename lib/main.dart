import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'core/diagnostics/app_diagnostics.dart';
import 'core/storage/preferences_provider.dart';
import 'features/account/application/account_providers.dart';
import 'features/downloads/application/downloads_providers.dart';
import 'features/downloads/data/download_store.dart';
import 'features/notifications/application/notification_worker.dart';
import 'features/settings/data/shared_prefs_user_stats_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ImageCache imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 100;
  imageCache.maximumSizeBytes = 150 * 1024 * 1024;

  // Sign-in is optional. A failed init keeps the whole app usable as a guest.
  bool firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } on Object catch (error) {
    AppDiagnostics.add(
      DiagnosticCategory.app,
      'firebase_init_failed: ${error.runtimeType}',
    );
    firebaseReady = false;
  }

  // The download database is needed by the first screens, so it stays on the
  // critical path. Everything else that is not needed for the first frame is
  // started after the UI appears.
  final DownloadStore downloadStore = DownloadStore();
  await downloadStore.open();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        downloadStoreProvider.overrideWithValue(downloadStore),
        firebaseReadyProvider.overrideWithValue(firebaseReady),
      ],
      child: const MlordApp(),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_startBackgroundServices(prefs));
  });
}

/// Work that can run after the first frame without delaying startup.
Future<void> _startBackgroundServices(SharedPreferences prefs) async {
  try {
    await SharedPrefsUserStatsRepository(prefs).recordOpen(DateTime.now());
  } on Object catch (error) {
    AppDiagnostics.add(
      DiagnosticCategory.app,
      'stats_open_failed: ${error.runtimeType}',
    );
  }
  if (!Platform.isAndroid) return;
  try {
    await Workmanager().initialize(mlordNotificationCallbackDispatcher);
  } on Object catch (error) {
    AppDiagnostics.add(
      DiagnosticCategory.app,
      'workmanager_init_failed: ${error.runtimeType}',
    );
  }
}
