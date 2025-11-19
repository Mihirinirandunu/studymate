import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:studyapp_frontend/models/subject_model.dart';
import 'dart:convert';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'package:studyapp_frontend/config.dart';

class ApiService {
  static String get _baseUrl => AppConfig.baseUrl;

  // 🔹 AUTH HEADERS WITH TOKEN
  static Future<Map<String, String>> getAuthHeaders() async {
    final token = StorageService.getToken();
    print('🔴 DEBUG: Using token: $token');

    return {
      'Content-Type': 'application/json; charset=UTF-8',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> registerUser(
    String name,
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/register'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'name': name,
        'email': email,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<void> testConnection() async {
    try {
      print('🔴 DEBUG: Testing connection to: $_baseUrl');
      final response = await http
          .get(Uri.parse('$_baseUrl'))
          .timeout(const Duration(seconds: 5));

      print('🔴 DEBUG: Connection test successful: ${response.statusCode}');
      print('🔴 DEBUG: Response: ${response.body}');
    } catch (e) {
      print('🔴 DEBUG: Connection test failed: $e');
    }
  }

  static Future<Map<String, dynamic>> loginUser(
    String email,
    String password,
  ) async {
    try {
      print('🔴 DEBUG: Logging in at: $_baseUrl/login');

      final response = await http
          .post(
            Uri.parse('$_baseUrl/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      print('🔴 DEBUG: Login response status: ${response.statusCode}');
      print('🔴 DEBUG: Login response body: ${response.body}');

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return responseBody;
      } else {
        throw Exception(responseBody['message'] ?? 'Login failed');
      }
    } on TimeoutException {
      throw Exception('Connection timed out. Please try again.');
    } on SocketException {
      throw Exception('No internet connection or server is down.');
    } catch (e) {
      print('🔴 DEBUG: Login error: $e');
      throw Exception(e.toString().replaceAll("Exception: ", ""));
    }
  }

  Future<List<Subject>> getSubjects() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/subjects'),
        headers: await getAuthHeaders(),
      );
      if (response.statusCode == 200) {
        return subjectFromJson(response.body);
      } else {
        throw Exception('Failed to load subjects. Error: ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to connect to the server: $e');
    }
  }

  Future<Subject> createSubject(String name) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/subjects'),
      headers: await getAuthHeaders(),
      body: jsonEncode(<String, String>{'name': name}),
    );
    if (response.statusCode == 201) {
      return Subject.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create subject. Error: ${response.body}');
    }
  }

  Future<void> deleteSubject(String subjectId) async {
    try {
      final headers = await getAuthHeaders();
      final response = await http
          .delete(Uri.parse('$_baseUrl/subjects/$subjectId'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return; // Success
      } else {
        throw Exception('Failed to delete subject: ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception('Connection timed out while deleting subject.');
    } on SocketException {
      throw Exception('No internet connection or server is down.');
    } catch (e) {
      throw Exception('Failed to delete subject: $e');
    }
  }

  // Make your notes functions non-static and secure
}
