import 'package:flutter/foundation.dart';
import '../utils/network_helper.dart';

class AppConfig {
  static const int port = 3002;

  /// Get the full API URL - async but works everywhere
  static Future<String> get baseUrl async {
    final ip = await NetworkHelper.getServerIP();

    // For production/web, use HTTPS
    if (kIsWeb || kReleaseMode) {
      return 'https://$ip/api';
    }

    // For development, use HTTP
    return 'http://$ip:$port/api';
  }

  /// For synchronous needs (use carefully)
  static String get baseUrlSync {
    // Use a default - app will work on emulator out of the box
    if (kReleaseMode) {
      return 'https://your-api.com/api';
    }

    // In debug mode, assume emulator
    return 'http://10.0.2.2:$port/api';
  }
}
