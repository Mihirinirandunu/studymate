import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyapp_frontend/config.dart';
import 'package:studyapp_frontend/services/storage_service.dart';
import '../models/resource_model.dart';
import './api_service.dart';

class ResourceService {
  static String get baseUrl {
    final url = AppConfig.baseUrl;
    print('🟢 DEBUG: Base URL: $url');
    return url;
  }

  static Future<bool> testServerConnection() async {
    try {
      print('🟢 DEBUG: Testing connection to: $baseUrl');

      final response = await http
          .get(Uri.parse(baseUrl), headers: await _getHeaders())
          .timeout(Duration(seconds: 10));

      print('🟢 DEBUG: Connection test status: ${response.statusCode}');
      return response.statusCode == 200;
    } catch (e) {
      print('🔴 DEBUG: Server connection test failed: $e');
      return false;
    }
  }

  static Future<Map<String, String>> _getHeaders() async {
    return await ApiService.getAuthHeaders();
  }

  // Get resources for a subject
  static Future<List<Resource>> getResourcesBySubject(String subjectId) async {
    try {
      print('🔴 DEBUG: Getting resources for subject: $subjectId');
      final url = await baseUrl;
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$url/api/resources/subject/$subjectId'),
        headers: headers,
      );

      print('🔴 DEBUG: Resources response status: ${response.statusCode}');
      print('🔴 DEBUG: Resources response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('🔴 DEBUG: Found ${data.length} resources');
        final resources = data.map((json) => Resource.fromJson(json)).toList();
        return resources;
      } else {
        throw Exception(
          'Failed to load resources from server: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('🔴 DEBUG: Error loading resources: $e');
      rethrow;
    }
  }

  // Search resources in a subject
  static Future<List<Resource>> searchResources(
    String subjectId,
    String query,
  ) async {
    final url = await baseUrl;
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$url/resources/subject/$subjectId/search?q=$query'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((json) => Resource.fromJson(json)).toList();
    } else if (response.statusCode == 401) {
      throw Exception('Authentication failed');
    } else {
      throw Exception('Failed to search resources');
    }
  }

  // Create a new resource
  static Future<Resource> createResource(Resource resource) async {
    final url = await baseUrl;
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$url/resources'),
      headers: headers,
      body: json.encode(resource.toJson()),
    );

    if (response.statusCode == 201) {
      return Resource.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to create resource');
    }
  }

  // Update resource
  static Future<Resource> updateResource(Resource resource) async {
    final url = await baseUrl;
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$url/resources/${resource.id}'),
      headers: headers,
      body: json.encode(resource.toJson()),
    );

    if (response.statusCode == 200) {
      return Resource.fromJson(json.decode(response.body));
    } else {
      throw Exception('Failed to update resource');
    }
  }

  // Delete resource
  static Future<void> deleteResource(String resourceId) async {
    final url = await baseUrl;
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$url/resources/$resourceId'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete resource');
    }
  }

  // Upload resource with file
  static Future<Resource> uploadResource({
    required String name,
    required ResourceType type,
    required String subjectId,
    required PlatformFile file,
  }) async {
    try {
      print('🟢 DEBUG: Testing server connection...');
      final isConnected = await testServerConnection();
      if (!isConnected) {
        throw Exception('Server is not reachable');
      }

      final token = StorageService.getToken();
      if (token == null) {
        throw Exception('Authentication required');
      }

      print('🟢 DEBUG: Starting upload to: $baseUrl/upload');

      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));

      // Add headers
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      // Add fields
      request.fields['name'] = name;
      request.fields['type'] = type
          .toString()
          .split('.')
          .last; // 'doc', 'video', etc.
      request.fields['subjectId'] = subjectId;

      // Handle file attachment
      http.MultipartFile multipartFile;
      if (file.bytes != null) {
        multipartFile = http.MultipartFile.fromBytes(
          'file',
          file.bytes!,
          filename: file.name,
        );
      } else if (file.path != null) {
        multipartFile = await http.MultipartFile.fromPath(
          'file',
          file.path!,
          filename: file.name,
        );
      } else {
        throw Exception('No file data available');
      }

      request.files.add(multipartFile);

      print('🟢 DEBUG: Sending request with:');
      print('  - Name: $name');
      print('  - Type: ${type.toString().split('.').last}');
      print('  - Subject ID: $subjectId');
      print('  - File: ${file.name} (${file.size} bytes)');
      // Send request with timeout
      final streamedResponse = await request.send().timeout(
        Duration(seconds: 30),
      );

      // Get the response
      final response = await http.Response.fromStream(streamedResponse);

      print('🔴 DEBUG: Upload response status: ${response.statusCode}');
      print('🔴 DEBUG: Upload response body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = json.decode(response.body);
        print('🔴 DEBUG: Upload successful!');
        return Resource.fromJson(data);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else if (response.statusCode == 413) {
        throw Exception('File too large. Please try a smaller file.');
      } else if (response.statusCode == 400) {
        throw Exception('Bad request. Please check file format and size.');
      } else {
        throw Exception(
          'Server error: ${response.statusCode} - ${response.body}',
        );
      }
    } on TimeoutException {
      throw Exception(
        'Upload timed out. Please check your internet connection and try again.',
      );
    } on SocketException catch (e) {
      print('🔴 DEBUG: SocketException details: $e');
      throw Exception(
        'No internet connection or server is down. Please check your connection.',
      );
    } on FormatException catch (e) {
      print('🔴 DEBUG: FormatException: $e');
      throw Exception('Invalid server response format.');
    } on FileSystemException catch (e) {
      throw Exception(
        'Cannot read file: ${e.message}. Please try selecting the file again.',
      );
    } catch (e) {
      print('🔴 DEBUG: Upload error details: $e');
      print('🔴 DEBUG: Error type: ${e.runtimeType}');
      print('🔴 DEBUG: Stack trace: $e');
      rethrow;
    }
  }

  static Future<void> debugBackendConnection() async {
    print('🔍 DEBUG: Backend Connection Test');
    print('Base URL: $baseUrl');

    try {
      // Test 1: Public endpoint
      print('\n1. Testing public endpoint...');
      final publicResponse = await http
          .get(
            Uri.parse('$baseUrl/test'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(Duration(seconds: 5));

      print('   Status: ${publicResponse.statusCode}');
      print('   Response: ${publicResponse.body}');

      // Test 2: Auth endpoint (if token exists)
      final token = StorageService.getToken();
      if (token != null) {
        print('\n2. Testing auth endpoint...');
        final authResponse = await http
            .get(
              Uri.parse('$baseUrl/debug/test-auth'),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(Duration(seconds: 5));

        print('   Status: ${authResponse.statusCode}');
        print('   Response: ${authResponse.body}');
      }
    } catch (e) {
      print('❌ Connection test failed: $e');
    }
  }

  // Simple offline support - store pending operations
  static Future<void> addToPendingOperations(
    Map<String, dynamic> operation,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingKey = 'pending_resource_operations';

      final existingOperations = prefs.getStringList(pendingKey) ?? [];
      existingOperations.add(json.encode(operation));

      await prefs.setStringList(pendingKey, existingOperations);
      print('🔴 DEBUG: Added operation to pending queue: ${operation['type']}');
    } catch (e) {
      print('🔴 DEBUG: Failed to add pending operation: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingOperations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingKey = 'pending_resource_operations';

      final operations = prefs.getStringList(pendingKey) ?? [];
      return operations
          .map((op) => json.decode(op) as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('🔴 DEBUG: Failed to get pending operations: $e');
      return [];
    }
  }

  static Future<bool> hasPendingOperations() async {
    final operations = await getPendingOperations();
    return operations.isNotEmpty;
  }

  static Future<void> clearPendingOperations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingKey = 'pending_resource_operations';
      await prefs.remove(pendingKey);
      print('🔴 DEBUG: Cleared pending operations');
    } catch (e) {
      print('🔴 DEBUG: Failed to clear pending operations: $e');
    }
  }

  // Debug function to check configuration
  static Future<void> debugConfig() async {
    print('🟢 DEBUG: Checking configuration...');
    try {
      final url = await baseUrl;
      print('🟢 DEBUG: Base URL: $url');
      print('🟢 DEBUG: URL parsed: ${Uri.parse(url)}');
      print('🟢 DEBUG: URL is valid: ${Uri.parse(url).isAbsolute}');

      final token = StorageService.getToken();
      print('🟢 DEBUG: Token exists: ${token != null}');
      if (token != null) {
        print('🟢 DEBUG: Token length: ${token.length}');
        print('🟢 DEBUG: Token parts: ${token.split('.').length}');
      }
    } catch (e) {
      print('🔴 DEBUG: Configuration error: $e');
    }
  }
}
