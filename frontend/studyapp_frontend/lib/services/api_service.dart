import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:studyapp_frontend/models/subject_model.dart';
import 'dart:convert';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'package:studyapp_frontend/config.dart';

class ApiService {
  static String get _baseUrl => AppConfig.baseUrl;

  static void debugBaseUrl() {
    print('🔍 DEBUG BASE URL ======================');
    print('Type of AppConfig.baseUrl: ${AppConfig.baseUrl.runtimeType}');
    print('Value of AppConfig.baseUrl: ${AppConfig.baseUrl}');
    print('Type of _baseUrl: ${_baseUrl.runtimeType}');
    print('Value of _baseUrl: $_baseUrl');
    print('🔍 END DEBUG ======================\n');
  }

  // 🔹 AUTH HEADERS WITH TOKEN
  static Future<Map<String, String>> getAuthHeaders() async {
    try {
      print('🟡 DEBUG: Getting token from StorageService...');
      final token = StorageService.getToken();
      print('🟡 DEBUG: Retrieved token: "$token"');

      if (token == null) {
        print('🔴 ERROR: Token is NULL');
        throw Exception('No authentication token found. Please log in again.');
      }

      if (token.isEmpty) {
        print('🔴 ERROR: Token is EMPTY string');
        throw Exception('Token is empty. Please log in again.');
      }

      final parts = token.split('.');
      if (parts.length != 3) {
        print(
          '🔴 ERROR: Token does not look like a valid JWT. Parts: ${parts.length}',
        );
        print('🔴 ERROR: Token: $token');
      } else {
        print('🟢 DEBUG: Token has valid JWT structure (3 parts)');
      }

      return {
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Bearer $token',
      };
    } catch (e) {
      print('🔴 ERROR in getAuthHeaders: $e');
      rethrow;
    }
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
          .get(Uri.parse(_baseUrl))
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
      debugBaseUrl();
      print('🟡 DEBUG: Logging in at: $_baseUrl/login');

      final response = await http
          .post(
            Uri.parse('$_baseUrl/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      print('🟡 DEBUG: Login response status: ${response.statusCode}');
      print('🟡 DEBUG: Login response body: ${response.body}');

      final responseBody = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Check where the token is in the response
        print('🟡 DEBUG: Full response structure:');
        responseBody.forEach((key, value) {
          // Limit output to 50 characters inline
          final valueStr = value.toString();
          final limitedValue = valueStr.length > 50
              ? '${valueStr.substring(0, 50)}...'
              : valueStr;
          print('  $key: $limitedValue');
        });

        // Try to find the token in common locations
        final token =
            responseBody['token'] ??
            responseBody['access_token'] ??
            responseBody['accessToken'] ??
            responseBody['jwt'] ??
            responseBody['auth_token'];

        print('🟡 DEBUG: Extracted token: $token');

        if (token != null && token is String) {
          print('🟢 DEBUG: Saving token to storage');
          await StorageService.saveToken(token);
          print('🟢 DEBUG: Token saved successfully');
        } else {
          print('🔴 ERROR: No token found in login response');
          throw Exception('No authentication token received from server');
        }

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

  // Add this to ApiService class
  static Future<void> debugToken() async {
    try {
      print('🔍 DEBUG TOKEN CHECK ======================');

      // Check what's in storage
      final token = StorageService.getToken();
      print('📱 Token from storage: "$token"');

      if (token == null) {
        print('❌ Token is NULL');
        return;
      }

      if (token.isEmpty) {
        print('❌ Token is EMPTY string');
        return;
      }

      // Check JWT structure
      final parts = token.split('.');
      print('🔑 Token has ${parts.length} parts');

      if (parts.length >= 2) {
        try {
          // Decode the payload (middle part)
          String payload = parts[1];
          // Add padding
          while (payload.length % 4 != 0) {
            payload += '=';
          }

          final decoded = utf8.decode(base64.decode(payload));
          final payloadJson = jsonDecode(decoded);

          print('📄 JWT Payload:');
          payloadJson.forEach((key, value) {
            print('   $key: $value');
          });

          // Check expiration
          final exp = payloadJson['exp'];
          if (exp != null) {
            final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
            final now = DateTime.now();
            final isExpired = now.isAfter(expiry);

            print('⏰ Token expiry: $expiry');
            print('⏰ Current time: $now');
            print(isExpired ? '❌ TOKEN EXPIRED' : '✅ Token still valid');
          }
        } catch (e) {
          print('⚠️ Could not decode JWT: $e');
        }
      }

      print('🔍 END TOKEN CHECK ======================\n');
    } catch (e) {
      print('🔥 Error in debugToken: $e');
    }
  }

  static Future<List<Subject>> getSubjects() async {
    try {
      print('🟡 DEBUG: Starting getSubjects()');

      final headers = await getAuthHeaders();
      print('🟡 DEBUG: Headers: $headers');

      final url = '$_baseUrl/subjects';
      print('🟡 DEBUG: Making GET request to: $url');

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(const Duration(seconds: 10));

      print('🟡 DEBUG: Response status: ${response.statusCode}');
      print('🟡 DEBUG: Response body: ${response.body}');

      if (response.statusCode == 200) {
        print('🟢 DEBUG: Successfully loaded subjects');
        return subjectFromJson(response.body);
      } else if (response.statusCode == 401) {
        print('🔴 ERROR: 401 Unauthorized - Token is invalid');
        // Clear invalid token
        await StorageService.deleteToken();
        throw Exception('Session expired. Please log in again.');
      } else if (response.statusCode == 403) {
        print('🔴 ERROR: 403 Forbidden');
        throw Exception('Access denied. Please check your permissions.');
      } else {
        print('🔴 ERROR: Failed with status ${response.statusCode}');
        throw Exception('Failed to load subjects. Error: ${response.body}');
      }
    } on TimeoutException {
      print('🔴 ERROR: Request timed out');
      throw Exception('Connection timed out. Please try again.');
    } on SocketException {
      print('🔴 ERROR: No internet connection');
      throw Exception('No internet connection or server is down.');
    } catch (e) {
      print('🔴 ERROR in getSubjects: $e');
      throw Exception('Failed to connect to the server: $e');
    }
  }

  static Future<Subject> createSubject(String name) async {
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

  static Future<void> deleteSubject(String subjectId) async {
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
}
