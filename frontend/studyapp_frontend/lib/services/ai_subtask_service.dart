import 'dart:convert';
import 'package:http/http.dart' as http;

class DateUtils {
  static DateTime parseSafe(String dateString, {DateTime? fallbackDate}) {
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      print('⚠️ Date parsing failed for: $dateString');
      return fallbackDate ?? DateTime.now();
    }
  }

  static DateTime? tryParse(String? dateString) {
    if (dateString == null || dateString.isEmpty) return null;
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      return null;
    }
  }
}

class AIServiceException implements Exception {
  final String message;
  final bool requiresSetup;

  AIServiceException(this.message, {this.requiresSetup = false});

  @override
  String toString() => message;
}

class AISubtaskService {
  static String _backendBaseUrl = 'http://10.0.2.2:3002/api/ai';

  static void setBackendUrl(String url) {
    _backendBaseUrl = '$url/api/ai';
    print('🌐 Backend URL set to: $_backendBaseUrl');
  }

  static String get backendUrl => _backendBaseUrl;

  static Future<List<Map<String, dynamic>>> generateSubtasks({
    required String mainTask,
    required String priority,
    required DateTime startDate,
    required DateTime endDate,
    bool useFallbackIfFailed = true,
  }) async {
    try {
      print('🌐 Sending request to: $_backendBaseUrl/generate-subtasks');

      final response = await http
          .post(
            Uri.parse('$_backendBaseUrl/generate-subtasks'),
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
          )
          .timeout(Duration(seconds: 10)); // Add timeout here

      print('📥 Received response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          final List<dynamic> subtasks = data['subtasks'] ?? [];
          print('✅ Successfully received ${subtasks.length} subtasks');

          return List<Map<String, dynamic>>.from(subtasks);
        } else {
          throw AIServiceException('Backend error: ${data['error']}');
        }
      } else if (response.statusCode == 400) {
        throw AIServiceException('Invalid request: Please check your input');
      } else if (response.statusCode == 500) {
        final errorData = jsonDecode(response.body);

        if (errorData['error']?.contains('Gemini') ??
            false || errorData['error']?.contains('API key') ??
            false) {
          throw AIServiceException(
            'AI service not configured on server. Please check backend configuration.',
            requiresSetup:
                false, // Changed to false - user can't fix this in app
          );
        }

        throw AIServiceException('Server error: ${errorData['error']}');
      } else if (response.statusCode == 503) {
        throw AIServiceException('AI service is currently unavailable');
      } else {
        throw AIServiceException('Request failed: ${response.statusCode}');
      }
    } on AIServiceException catch (e) {
      print('❌ AI Service Exception: ${e.message}');

      if (useFallbackIfFailed) {
        print('🔄 Falling back to local subtask generator');
        return _getFallbackSubtasks(mainTask, startDate, endDate);
      }
      rethrow;
    } on http.ClientException catch (e) {
      print('❌ Network error: $e');

      if (useFallbackIfFailed) {
        print('🔄 Falling back to local subtask generator');
        return _getFallbackSubtasks(mainTask, startDate, endDate);
      }

      throw AIServiceException(
        'Cannot connect to AI service. Please check your internet connection.',
      );
    } catch (e) {
      print('❌ Other error: $e');

      if (useFallbackIfFailed) {
        print('🔄 Falling back to local subtask generator');
        return _getFallbackSubtasks(mainTask, startDate, endDate);
      }

      throw AIServiceException('Failed to generate subtasks: $e');
    }
  }

  // Fallback subtasks
  static List<Map<String, dynamic>> _getFallbackSubtasks(
    String mainTask,
    DateTime startDate,
    DateTime endDate,
  ) {
    final subtaskTemplates = {
      'coursework': [
        {
          'name': 'Understand requirements',
          'estimated_hours': 2,
          'priority': 'High',
          'description': 'Review assignment guidelines',
        },
        {
          'name': 'Research materials',
          'estimated_hours': 3,
          'priority': 'High',
          'description': 'Gather relevant books and articles',
        },
        {
          'name': 'Create outline',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Plan the structure and flow',
        },
        {
          'name': 'Write first draft',
          'estimated_hours': 4,
          'priority': 'High',
          'description': 'Complete the initial version',
        },
        {
          'name': 'Review and revise',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Proofread and improve',
        },
        {
          'name': 'Final submission',
          'estimated_hours': 1,
          'priority': 'High',
          'description': 'Format and submit',
        },
      ],
      'project': [
        {
          'name': 'Define project scope',
          'estimated_hours': 2,
          'priority': 'High',
          'description': 'Clearly define requirements',
        },
        {
          'name': 'Plan timeline',
          'estimated_hours': 1,
          'priority': 'Medium',
          'description': 'Create schedule with milestones',
        },
        {
          'name': 'Gather resources',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Collect tools and materials',
        },
        {
          'name': 'Execute main work',
          'estimated_hours': 6,
          'priority': 'High',
          'description': 'Complete core project tasks',
        },
        {
          'name': 'Testing/quality check',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Test and verify quality',
        },
        {
          'name': 'Final delivery',
          'estimated_hours': 1,
          'priority': 'High',
          'description': 'Prepare final delivery',
        },
      ],
      'exam': [
        {
          'name': 'Review syllabus',
          'estimated_hours': 1,
          'priority': 'Medium',
          'description': 'Understand exam format',
        },
        {
          'name': 'Study key concepts',
          'estimated_hours': 4,
          'priority': 'High',
          'description': 'Master main topics',
        },
        {
          'name': 'Practice problems',
          'estimated_hours': 3,
          'priority': 'High',
          'description': 'Solve practice questions',
        },
        {
          'name': 'Create cheat sheet',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Summarize key formulas',
        },
        {
          'name': 'Review past papers',
          'estimated_hours': 3,
          'priority': 'High',
          'description': 'Analyze previous questions',
        },
        {
          'name': 'Final revision',
          'estimated_hours': 2,
          'priority': 'High',
          'description': 'Consolidate learning',
        },
      ],
    };

    // Find matching template or use generic
    final taskLower = mainTask.toLowerCase();
    List<Map<String, dynamic>> template = [];

    for (final key in subtaskTemplates.keys) {
      if (taskLower.contains(key)) {
        template = subtaskTemplates[key]!;
        break;
      }
    }

    if (template.isEmpty) {
      // Generic template for any task
      template = [
        {
          'name': 'Plan and research',
          'estimated_hours': 2,
          'priority': 'High',
          'description': 'Plan approach and gather information',
        },
        {
          'name': 'Execute main work',
          'estimated_hours': 4,
          'priority': 'High',
          'description': 'Complete core components',
        },
        {
          'name': 'Review and refine',
          'estimated_hours': 2,
          'priority': 'Medium',
          'description': 'Check quality and improve',
        },
        {
          'name': 'Finalize and submit',
          'estimated_hours': 1,
          'priority': 'High',
          'description': 'Prepare final result',
        },
      ];
    }

    // Distribute dates evenly
    final totalDays = endDate.difference(startDate).inDays;
    final dateIncrement = (totalDays / (template.length + 1)).ceil();

    return List<Map<String, dynamic>>.from(
      template.asMap().map((index, subtask) {
        final subtaskDate = startDate.add(
          Duration(days: (index + 1) * dateIncrement),
        );
        return MapEntry(index, {
          ...subtask,
          'scheduled_date': subtaskDate.toIso8601String(),
        });
      }).values,
    );
  }

  // Test backend connection
  static Future<Map<String, dynamic>> testConnection() async {
    try {
      print('🌐 Testing connection to: $_backendBaseUrl/test');

      final response = await http
          .get(
            Uri.parse('$_backendBaseUrl/test'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(Duration(seconds: 5));

      print('📥 Test response: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'message': 'Connected successfully',
          'data': data,
        };
      } else {
        return {
          'success': false,
          'message': 'HTTP ${response.statusCode}',
          'error': response.body,
        };
      }
    } catch (e) {
      print('❌ Connection test failed: $e');
      return {
        'success': false,
        'message': 'Connection failed',
        'error': e.toString(),
        'url': _backendBaseUrl,
      };
    }
  }

  // Check if backend is reachable (simplified - no API key check needed)
  static Future<Map<String, dynamic>> isServiceAvailable() async {
    return await testConnection();
  }

  // Add this method to replace hasApiKeyConfigured
  static Future<Map<String, dynamic>> isConfigured() async {
    return await testConnection();
  }

  static Future<bool> isBackendConfigured() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_backendBaseUrl/test'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}
