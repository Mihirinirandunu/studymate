import 'dart:convert';
import 'package:http/http.dart' as http;

class AIResourceService {
  static const String _backendUrl = 'http://10.0.2.2:3002/api/ai';
  
  // Summarize a resource
  static Future<String> summarizeResource({
    required String resourceId,
    required String resourceName,
    required String resourceType,
    String? additionalContext,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/summarize-resource'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'resourceId': resourceId,
          'resourceName': resourceName,
          'resourceType': resourceType,
          'additionalContext': additionalContext,
          'summaryLength': 'medium', // Can be 'short', 'medium', 'detailed'
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['summary'];
        } else {
          throw Exception('Backend error: ${data['error']}');
        }
      } else {
        throw Exception('Request failed: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Resource summarization error: $e');
      rethrow;
    }
  }

  // Generate quiz from resource
  static Future<List<Map<String, dynamic>>> generateQuizFromResource({
    required String resourceId,
    required String resourceName,
    required String resourceType,
    int numberOfQuestions = 5,
    String difficulty = 'medium', // 'easy', 'medium', 'hard'
    List<String>? questionTypes, // ['multiple-choice', 'true-false', 'short-answer']
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/generate-quiz'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'resourceId': resourceId,
          'resourceName': resourceName,
          'resourceType': resourceType,
          'numberOfQuestions': numberOfQuestions,
          'difficulty': difficulty,
          'questionTypes': questionTypes ?? ['multiple-choice', 'true-false'],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['quizQuestions']);
        } else {
          throw Exception('Backend error: ${data['error']}');
        }
      } else {
        throw Exception('Request failed: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Quiz generation error: $e');
      rethrow;
    }
  }

  // Analyze resource for key concepts
  static Future<List<String>> extractKeyConcepts({
    required String resourceId,
    required String resourceName,
    int maxConcepts = 10,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/extract-concepts'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'resourceId': resourceId,
          'resourceName': resourceName,
          'maxConcepts': maxConcepts,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return List<String>.from(data['keyConcepts']);
        } else {
          throw Exception('Backend error: ${data['error']}');
        }
      } else {
        throw Exception('Request failed: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Key concepts extraction error: $e');
      rethrow;
    }
  }
}