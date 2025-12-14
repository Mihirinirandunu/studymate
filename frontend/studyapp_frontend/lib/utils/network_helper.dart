// lib/utils/simple_network_helper.dart
import 'dart:io';
import 'package:flutter/foundation.dart';

class NetworkHelper {
  static String? _cachedIP;

  /// Get server IP - automatically detects based on environment
  static Future<String> getServerIP() async {
    if (_cachedIP != null) return _cachedIP!;

    // For web or production - use fixed domain
    if (kIsWeb || kReleaseMode) {
      _cachedIP = 'your-production-api.com';
      return _cachedIP!;
    }

    // Android emulator
    if (Platform.isAndroid) {
      _cachedIP = '10.0.2.2'; // Standard Android emulator IP
      return _cachedIP!;
    }

    // iOS simulator
    if (Platform.isIOS) {
      _cachedIP = 'localhost';
      return _cachedIP!;
    }

    // Physical device - try common IPs
    _cachedIP = await _findPhysicalDeviceIP();
    return _cachedIP!;
  }

  /// Try to find the server IP for physical devices
  static Future<String> _findPhysicalDeviceIP() async {
    // Your most commonly used IPs
    final commonIPs = [
      '192.168.43.98', // Your mobile hotspot
      '192.168.1.100', // Common home WiFi
      '192.168.0.100', // Another common home WiFi
      '192.168.1.101',
      '192.168.0.101',
    ];

    // Try each IP
    for (var ip in commonIPs) {
      if (await _canConnect(ip, 3002)) {
        print('✅ Found server at: $ip');
        return ip;
      }
    }

    // If nothing works, return the most likely one
    print('⚠️ Could not auto-detect IP, using default');
    return '192.168.43.98';
  }

  /// Test if we can connect to an IP:Port
  static Future<bool> _canConnect(String ip, int port) async {
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: Duration(seconds: 1),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Manually set IP (optional, for when you change networks)
  static void setManualIP(String ip) {
    _cachedIP = ip;
  }
}
