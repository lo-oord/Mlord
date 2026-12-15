import 'dart:io';

import 'package:workmanager/workmanager.dart';

import 'notification_worker.dart';

/// Unique name of the one periodic chapter check task.
const String kChapterCheckTaskUniqueName = 'mlord.newChaptersCheck';
const String kChapterCheckTaskName = 'mlordCheckNewChapters';

/// Registers, updates or cancels the periodic background check.
///
/// Android runs periodic work in a flexible window: 20 minutes is the minimum
/// sensible period (the platform floor is 15), and Doze or battery optimization
/// may move a run later. No Timer or foreground service is used.
Future<void> syncChapterCheckTask({
  required bool enabled,
  required bool notifyChapters,
  required int intervalMinutes,
  bool reschedule = false,
}) async {
  if (!Platform.isAndroid) return;
  final Workmanager manager = Workmanager();
  if (!enabled || !notifyChapters) {
    try {
      await manager.cancelByUniqueName(kChapterCheckTaskUniqueName);
    } on Object {
      // Nothing registered yet.
    }
    return;
  }
  final int minutes = intervalMinutes < 20 ? 20 : intervalMinutes;
  try {
    await manager.registerPeriodicTask(
      kChapterCheckTaskUniqueName,
      kChapterCheckTaskName,
      frequency: Duration(minutes: minutes),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresCharging: false,
      ),
      existingWorkPolicy: reschedule
          ? ExistingPeriodicWorkPolicy.update
          : ExistingPeriodicWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 20),
    );
  } on Object {
    // A plugin failure keeps the app running; the next start tries again.
  }
}
