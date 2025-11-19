import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static late SharedPreferences _prefs;

  // Call this in main.dart to initialize
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // --- Biometrics ---
  static Future<void> setBiometricEnabled(bool value) async {
    await _prefs.setBool('useBiometrics', value);
  }

  static bool isBiometricEnabled() {
    return _prefs.getBool('useBiometrics') ?? false;
  }

  // --- Auth Token ---
  static Future<void> saveToken(String token) async {
    await _prefs.setString('authToken', token);
  }

  static String? getToken() {
    return _prefs.getString('authToken');
  }

  static Future<void> deleteToken() async {
    await _prefs.remove('authToken');
  }
}
