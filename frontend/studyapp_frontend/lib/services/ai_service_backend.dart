import 'dart:convert';
import 'package:http/http.dart' as http;

class AIServiceBackend {
  static const String _backendUrl = 'http://10.0.2.2:3002/api/ai'; // Your backend
  
  // Generate subtasks via backend (NO API key needed in Flutter)
  static Future<List<Map<String, dynamic>>> generateSubtasks({
    required String mainTask,
    required String priority,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      print('🌐 Sending request to backend...');
      
      final response = await http.post(
        Uri.parse('$_backendUrl/generate-subtasks'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'mainTask': mainTask,
          'priority': priority,
          'startDate': startDate.toIso8601String(),
          'endDate': endDate.toIso8601String(),
        }),
      );

      print('📥 Backend response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['success'] == true) {
          final List<dynamic> subtasks = data['subtasks'] ?? [];
          print('✅ Successfully received ${subtasks.length} subtasks');
          
          return List<Map<String, dynamic>>.from(subtasks);
        } else {
          throw Exception('Backend error: ${data['error']}');
        }
      } else if (response.statusCode == 400) {
        throw Exception('Bad request: ${response.body}');
      } else if (response.statusCode == 500) {
        throw Exception('Server error: ${response.body}');
      } else {
        throw Exception('Request failed: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Backend AI service error: $e');
      rethrow;
    }
  }
  
  // Test backend connection
  static Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/test'),
        headers: {'Accept': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      print('❌ Backend connection test failed: $e');
      return false;
    }
  }
}