class AppConfig {
  static const bool useEmulator = false; // change this easily later

  static String get baseUrl {
    if (useEmulator) {
      return 'http://10.0.2.2:3002/api';
    } else {
      return 'http://192.168.1.21:3002/api'; // your computer's IP
    }
  }
}
