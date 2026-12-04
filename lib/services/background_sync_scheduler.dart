import 'package:workmanager/workmanager.dart';

class BackgroundSyncScheduler {
  static const String _taskName = 'offlineVisitSync';

  static const String _uniqueTaskName =
      'offline-visit-sync-oneoff';

  Future<void> scheduleSync() async {
    await Workmanager().registerOneOffTask(
      _uniqueTaskName,
      _taskName,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      existingWorkPolicy: ExistingWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
    );
  }
}
