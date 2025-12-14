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
  static Future<String> get _baseUrl async {
    return await AppConfig.baseUrl;
  }

  static Future<bool> testServerConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl'), headers: await _getHeaders())
          .timeout(Duration(seconds: 10));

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
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$_baseUrl/resources/subject/$subjectId'),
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
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$_baseUrl/resources/subject/$subjectId/search?q=$query'),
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
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/resources'),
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
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$_baseUrl/resources/${resource.id}'),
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
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$_baseUrl/resources/$resourceId'),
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
      // First test server connection
      final isServerReachable = await testServerConnection();
      if (!isServerReachable) {
        throw Exception(
          'Server is not reachable. Please check your internet connection and server status.',
        );
      }

      final token = await StorageService.getToken();
      if (token == null) {
        throw Exception('Authentication required. Please login again.');
      }

      print('🔴 DEBUG: Starting file upload for: $name');
      print('🔴 DEBUG: File details for upload:');
      print('🔴 DEBUG: - Name: ${file.name}');
      print('🔴 DEBUG: - Size: ${file.size}');
      print('🔴 DEBUG: - Path: ${file.path}');
      print('🔴 DEBUG: - Bytes available: ${file.bytes != null}');
      print('🔴 DEBUG: Server URL: $_baseUrl/upload');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/upload'),
      );

      // Add headers
      request.headers['Authorization'] = 'Bearer $token';

      // Add fields
      request.fields['name'] = name;
      request.fields['type'] = type.toString().split('.').last;
      request.fields['subjectId'] = subjectId;

      // FIXED: Multiple approaches to read the file
      http.MultipartFile multipartFile;

      // Approach 1: Try using bytes directly
      if (file.bytes != null && file.bytes!.isNotEmpty) {
        print('🔴 DEBUG: Using file bytes (${file.bytes!.length} bytes)');
        multipartFile = http.MultipartFile.fromBytes(
          'file',
          file.bytes!,
          filename: file.name,
        );
      }
      // Approach 2: Try using file path
      else if (file.path != null && await File(file.path!).exists()) {
        print('🔴 DEBUG: Using file path: ${file.path}');
        multipartFile = await http.MultipartFile.fromPath(
          'file',
          file.path!,
          filename: file.name,
        );
      }
      // Approach 3: Last resort - read the file as bytes from path
      else if (file.path != null) {
        print('🔴 DEBUG: Reading file bytes from path: ${file.path}');
        final fileData = await File(file.path!).readAsBytes();
        multipartFile = http.MultipartFile.fromBytes(
          'file',
          fileData,
          filename: file.name,
        );
      } else {
        throw Exception(
          'Cannot read file. No file data available. Please try selecting the file again.',
        );
      }

      request.files.add(multipartFile);

      print('🔴 DEBUG: Sending upload request...');

      // Send request with timeout
      final streamedResponse = await request.send().timeout(
        Duration(seconds: 30),
      );

      // Get the response
      final response = await http.Response.fromStream(streamedResponse);

      print('🔴 DEBUG: Upload response status: ${response.statusCode}');
      print('🔴 DEBUG: Upload response body: ${response.body}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        print('🔴 DEBUG: Upload successful!');
        return Resource.fromJson(data);
      } else if (response.statusCode == 401) {
        throw Exception('Authentication failed. Please login again.');
      } else if (response.statusCode == 413) {
        throw Exception('File too large. Please try a smaller file.');
      } else {
        throw Exception(
          'Server error: ${response.statusCode} - ${response.body}',
        );
      }
    } on TimeoutException {
      throw Exception(
        'Upload timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw Exception(
        'No internet connection or server is down. Please check your connection.',
      );
    } on FileSystemException catch (e) {
      throw Exception(
        'Cannot read file: ${e.message}. Please try selecting the file again.',
      );
    } catch (e) {
      print('🔴 DEBUG: Upload error details: $e');
      print('🔴 DEBUG: Error type: ${e.runtimeType}');
      rethrow;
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
}
