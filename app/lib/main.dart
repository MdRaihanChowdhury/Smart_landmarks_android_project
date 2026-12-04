import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';

import 'screens/home_screen.dart';
import 'services/background_sync_service.dart';

const String offlineSyncTask = 'offlineVisitSync';

const String periodicSyncTaskName =
    'landmark-offline-sync-periodic';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    DartPluginRegistrant.ensureInitialized();

    try {
      if (task == offlineSyncTask) {
        return await BackgroundSyncService()
            .syncPendingVisits();
      }

      return true;
    } catch (e) {
      debugPrint('BACKGROUND WORKER ERROR: $e');
      return false;
    }
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: true,
  );

  // Register a periodic fallback sync task.
  final isAlreadyScheduled =
  await Workmanager().isScheduledByUniqueName(
    periodicSyncTaskName,
  );

  if (!isAlreadyScheduled) {
    await Workmanager().registerPeriodicTask(
      periodicSyncTaskName,
      offlineSyncTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(seconds: 30),
    );
  }

  runApp(const SmartLandmarksApp());
}

class SmartLandmarksApp extends StatelessWidget {
  const SmartLandmarksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Landmarks',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087F8C),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F9FA),
      ),
      home: const HomeScreen(),
    );
  }
}
