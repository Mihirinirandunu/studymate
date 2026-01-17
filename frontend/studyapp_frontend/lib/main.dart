import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:studyapp_frontend/services/ai_subtask_service.dart';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'package:studyapp_frontend/screens/tasks_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await StorageService.init();
  await NotificationService.initialize();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await _testBackendConnection();

  NotificationService.debugTimezoneInfo();

  runApp(MyApp());
}

Future<void> _testBackendConnection() async {
  print('🔍 Testing backend connection...');

  // Try different URLs for different platforms
  final testUrls = [
    'http://10.0.2.2:3002', // Android emulator
    'http://localhost:3002', // iOS simulator
  ];

  for (var url in testUrls) {
    print('🔄 Trying: $url');
    AISubtaskService.setBackendUrl(url);

    final result = await AISubtaskService.testConnection();
    if (result['success'] == true) {
      print('✅ Connected to backend at: $url');
      return;
    }
  }

  print('⚠️ Could not connect to backend. AI features may not work.');
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Mate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: SplashScreen(
        onSplashComplete: (context) {},
      ), // 👈 start from splash screen
    );
  }
}
