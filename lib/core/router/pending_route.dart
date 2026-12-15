import 'package:flutter/foundation.dart';

/// Route to open after the splash screen, set by a notification tap that
/// launched the app from a closed state.
final ValueNotifier<String?> pendingNotificationRoute =
    ValueNotifier<String?>(null);
