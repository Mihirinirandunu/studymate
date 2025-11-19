import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class TaskStorageService {
  static const String _tasksKey = 'saved_tasks';

  static Future<void> saveTasks(List<Map<String, dynamic>> tasks) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Convert to proper JSON
      final List<Map<String, dynamic>> tasksToSave = tasks.map((task) {
        return {
          'id': task['id'],
          'name': task['name'],
          'priority': task['priority'],
          'hasReminder': task['hasReminder'] ?? false,
          'isCompleted': task['isCompleted'] ?? false,
          'createdAt': task['createdAt']?.toIso8601String(),
          'notificationId': task['notificationId'],
        };
      }).toList();

      // Use json.encode for proper JSON serialization
      final String tasksJson = json.encode(tasksToSave);
      await prefs.setString(_tasksKey, tasksJson);

      print('💾 Saved ${tasks.length} tasks');
    } catch (e) {
      print('❌ Error saving tasks: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? tasksJson = prefs.getString(_tasksKey);

      if (tasksJson == null || tasksJson.isEmpty) {
        print('📭 No tasks found in storage');
        return [];
      }

      // Use json.decode for proper JSON parsing
      final List<dynamic> tasksList = json.decode(tasksJson);
      final List<Map<String, dynamic>> tasks = [];

      for (var taskData in tasksList) {
        if (taskData is Map<String, dynamic>) {
          tasks.add({
            'id': taskData['id'] ?? '',
            'name': taskData['name'] ?? '',
            'priority': taskData['priority'] ?? 'Medium',
            'hasReminder': taskData['hasReminder'] ?? false,
            'isCompleted': taskData['isCompleted'] ?? false,
            'createdAt': taskData['createdAt'] != null
                ? DateTime.parse(taskData['createdAt'])
                : DateTime.now(),
            'notificationId': taskData['notificationId'],
          });
        }
      }

      print('💾 Loaded ${tasks.length} tasks from storage');
      return tasks;
    } catch (e) {
      print('❌ Error loading tasks: $e');
      return [];
    }
  }
}
