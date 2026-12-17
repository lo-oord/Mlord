import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:workmanager/workmanager.dart';

import 'app.dart';
import 'core/storage/preferences_provider.dart';
import 'core/storage/secure_local_storage.dart';
import 'core/supabase/supabase_config.dart';
import 'features/account/application/account_providers.dart';
import 'features/downloads/application/downloads_providers.dart';
import 'features/downloads/data/download_store.dart';
import 'features/notifications/application/notification_worker.dart';
import 'features/settings/data/shared_prefs_user_stats_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await SharedPrefsUserStatsRepository(prefs).recordOpen(DateTime.now());
  final ImageCache imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 100;
  imageCache.maximumSizeBytes = 150 * 1024 * 1024;
  final DownloadStore downloadStore = DownloadStore();
  await downloadStore.open();
  if (Platform.isAndroid) {
    await Workmanager().initialize(mlordNotificationCallbackDispatcher);
  }

  // Sign-in is optional. A failed init keeps the whole app usable as a guest.
  bool supabaseReady = false;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          localStorage: SecureLocalStorage(),
          authFlowType: AuthFlowType.pkce,
        ),
      );
      supabaseReady = true;
    } on Object {
      supabaseReady = false;
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        downloadStoreProvider.overrideWithValue(downloadStore),
        supabaseReadyProvider.overrideWithValue(supabaseReady),
      ],
      child: const MlordApp(),
    ),
  );
}
