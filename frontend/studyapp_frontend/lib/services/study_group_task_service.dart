import 'dart:convert';
import 'package:googleapis/authorizedbuyersmarketplace/v1.dart';
import 'package:http/http.dart' as http;
import 'package:studyapp_frontend/screens/tasks_screen.dart';

class StudyGroupTaskService {
  static const String _baseUrl = 'http://localhost:3002/api';
  String? _authToken;

  // Set auth token (call this after user logs in)
  void setAuthToken(String token) {
    _authToken = token;
  }

  // Get all group tasks for a specific group
  Future<List<Task>> getGroupTasks(String groupId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/groups/$groupId/tasks'),
        headers: {'Authorization': 'Bearer $_authToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((taskData) => Task.fromMap(taskData)).toList();
      } else {
        throw Exception('Failed to load group tasks');
      }
    } catch (e) {
      print('Error getting group tasks: $e');
      return [];
    }
  }

  // Create a group task
  Future<Task> createGroupTask({
    required String groupId,
    required String name,
    required DateTime taskDate,
    String priority = 'Medium',
    bool hasReminder = false,
    DateTime? reminderDate,
    TimeOfDay? reminderTime,
    List<String>? assignedTo,
    bool isSharedTask = false,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/groups/$groupId/tasks'),
        headers: {
          'Authorization': 'Bearer $_authToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'priority': priority,
          'hasReminder': hasReminder,
          'reminderDate': reminderDate?.millisecondsSinceEpoch,
          'reminderTime': reminderTime != null
              ? '${reminderTime!.hours}:${reminderTime!.minutes}'
              : null,
          'taskDate': taskDate.millisecondsSinceEpoch,
          'assignedTo': assignedTo ?? [],
          'isSharedTask': isSharedTask,
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return Task.fromMap(data['task']);
      } else {
        throw Exception('Failed to create group task');
      }
    } catch (e) {
      print('Error creating group task: $e');
      rethrow;
    }
  }

  // Update a group task (completion status, etc.)
  Future<void> updateGroupTask(
    String taskId,
    Map<String, dynamic> updates,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/tasks/$taskId'),
        headers: {
          'Authorization': 'Bearer $_authToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(updates),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to update task');
      }
    } catch (e) {
      print('Error updating group task: $e');
      rethrow;
    }
  }

  // Get tasks assigned to me in groups
  Future<List<Task>> getMyAssignedGroupTasks() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/tasks/assigned-to-me'),
        headers: {'Authorization': 'Bearer $_authToken'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((taskData) => Task.fromMap(taskData)).toList();
      } else {
        throw Exception('Failed to load assigned tasks');
      }
    } catch (e) {
      print('Error getting assigned tasks: $e');
      return [];
    }
  }
}
