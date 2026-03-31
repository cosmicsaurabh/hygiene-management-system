import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'services/database_service.dart';
import 'providers/task_provider.dart';
import 'providers/offline_provider.dart';
import 'providers/voice_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/role_provider.dart';
import 'utils/mock_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: ".env");

  // Initialize SQLite
  await DatabaseService.database;

  // Seed data on first launch
  final seeded = await DatabaseService.getSetting('seeded');
  if (seeded != 'true') {
    for (final task in getSeedTasks()) {
      await DatabaseService.saveTask(task);
    }
    await DatabaseService.setSetting('seeded', 'true');
  }

  // Pre-load data
  final tasks = await DatabaseService.getAllTasks();
  final queue = await DatabaseService.getOfflineQueue();

  // Create notifiers
  final taskNotifier = TaskNotifier(tasks);
  final offlineQueueNotifier = OfflineQueueNotifier(taskNotifier, queue);
  final voiceNotifier = VoiceNotifier();
  final connectivityNotifier = ConnectivityNotifier();

  // Wire auto-sync: when coming back online, sync pending items
  connectivityNotifier.onBackOnline = () {
    if (offlineQueueNotifier.pendingCount > 0) {
      offlineQueueNotifier.syncAll();
    }
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: taskNotifier),
        ChangeNotifierProvider.value(value: offlineQueueNotifier),
        ChangeNotifierProvider.value(value: voiceNotifier),
        ChangeNotifierProvider.value(value: connectivityNotifier),
        ChangeNotifierProvider(create: (_) => RoleNotifier()),
        ChangeNotifierProvider(create: (_) => JanitorIdNotifier()),
      ],
      child: const WHMSApp(),
    ),
  );
}
