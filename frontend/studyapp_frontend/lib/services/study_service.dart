import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:studyapp_frontend/config.dart';

class StudyService {
  static Future<String> get _baseUrl async {
    return await AppConfig.baseUrl;
  }

  // Save study session
  static Future<bool> saveStudySession({
    required String userId,
    required DateTime startTime,
    required DateTime endTime,
    required int duration,
    required String sessionType,
    required int completedSessions,
    required int totalStudyTime,
  }) async {
    try {
      print('📡 Sending study session to backend...');
      print('📊 Session Data:');
      print('   User ID: $userId');
      print('   Duration: $duration minutes');
      print('   Sessions: $completedSessions');
      print('   Total Time: $totalStudyTime minutes');

      final Map<String, dynamic> requestBody = {
        'userId': userId,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'duration': duration,
        'sessionType': sessionType,
        'completedSessions': completedSessions,
        'totalStudyTime': totalStudyTime,
      };
      print('🔗 URL: $_baseUrl/study/save-session');
      print('📦 Request Body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse('$_baseUrl/study/save-session'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      print('📨 Response Status: ${response.statusCode}');
      print('📨 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        final bool success = jsonResponse['success'] == true;

        if (success) {
          print('✅ Study session saved successfully!');
        } else {
          print('❌ Backend returned success: false');
        }
        return success;
      } else {
        print('❌ HTTP Error: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('❌ Network Error: $e');
      return false;
    }
  }

  // Get user overview
  static Future<Map<String, dynamic>?> getUserOverview(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/study/user-overview/$userId'),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Ensure we're returning the correct data structure
        if (data.containsKey('data')) {
          // Convert dynamic to Map<String, dynamic>
          final dynamic responseData = data['data'];
          if (responseData is Map) {
            return Map<String, dynamic>.from(responseData);
          }
        }
        return {};
      }
      return null;
    } catch (e) {
      print('Error getting user overview: $e');
      return null;
    }
  }

  // Get daily stats
  static Future<Map<String, dynamic>?> getDailyStats(
    String userId, {
    String? date,
  }) async {
    try {
      String url = '$_baseUrl/study/daily-stats/$userId';
      if (date != null) {
        url += '?date=$date';
      }

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      }
      return null;
    } catch (e) {
      print('Error getting daily stats: $e');
      return null;
    }
  }

  // Get weekly stats
  static Future<Map<String, dynamic>?> getWeeklyStats(
    String userId, {
    int? year,
    int? week,
  }) async {
    try {
      String url = '$_baseUrl/study/weekly-stats/$userId?';
      if (year != null) url += 'year=$year&';
      if (week != null) url += 'week=$week';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      }
      return null;
    } catch (e) {
      print('Error getting weekly stats: $e');
      return null;
    }
  }

  // Get monthly stats
  static Future<Map<String, dynamic>?> getMonthlyStats(
    String userId, {
    int? year,
    int? month,
  }) async {
    try {
      String url = '$_baseUrl/study/monthly-stats/$userId?';
      if (year != null) url += 'year=$year&';
      if (month != null) url += 'month=$month';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'];
      }
      return null;
    } catch (e) {
      print('Error getting monthly stats: $e');
      return null;
    }
  }
}
