import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:googleapis/authorizedbuyersmarketplace/v1.dart'
    as google
    hide TimeOfDay;

class TaskStorageService {
  static const String _tasksKey = 'saved_tasks';

  static Future<void> saveTasks(List<Map<String, dynamic>> tasks) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      print('💾 [saveTasks] Saving ${tasks.length} tasks');

      // Convert to proper JSON - keep as int timestamps
      final List<Map<String, dynamic>> tasksToSave = tasks.map((task) {
        return {
          'id':
              task['id']?.toString() ??
              DateTime.now().millisecondsSinceEpoch.toString(),
          'name': task['name']?.toString() ?? 'Unnamed Task',
          'priority': task['priority']?.toString() ?? 'Medium',
          'hasReminder': task['hasReminder'] ?? false,
          'isCompleted': task['isCompleted'] ?? false,
          'createdAt': task['createdAt'] is DateTime
              ? (task['createdAt'] as DateTime).millisecondsSinceEpoch
              : (task['createdAt'] is int
                    ? task['createdAt']
                    : DateTime.now().millisecondsSinceEpoch),
          'notificationId': task['notificationId'],
          'taskDate': task['taskDate'] is DateTime
              ? (task['taskDate'] as DateTime).millisecondsSinceEpoch
              : (task['taskDate'] is int
                    ? task['taskDate']
                    : DateTime.now().millisecondsSinceEpoch),
          'isRepeating': task['isRepeating'] ?? false,
          'repeatType': task['repeatType']?.toString() ?? 'none',
          'reminderDate': task['reminderDate'] is DateTime
              ? (task['reminderDate'] as DateTime).millisecondsSinceEpoch
              : (task['reminderDate'] is int ? task['reminderDate'] : null),
          'reminderTime': task['reminderTime'] is TimeOfDay
              ? '${(task['reminderTime'] as TimeOfDay).hour}:${(task['reminderTime'] as TimeOfDay).minute}'
              : task['reminderTime']?.toString(),
        };
      }).toList();

      final String tasksJson = json.encode(tasksToSave);
      print('📊 JSON saved with ${tasksToSave.length} tasks');

      await prefs.setString(_tasksKey, tasksJson);
      print('✅ [saveTasks] Tasks saved successfully');
    } catch (e) {
      print('❌ [saveTasks] Error: $e');
      print('❌ [saveTasks] Stack trace: ${e.toString()}');
    }
  }

  static Future<List<Map<String, dynamic>>> loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? tasksJson = prefs.getString(_tasksKey);

      if (tasksJson == null || tasksJson.isEmpty) {
        print('📭 [loadTasks] No tasks found in storage');
        return [];
      }

      final List<dynamic> tasksList = json.decode(tasksJson);
      print('📊 [loadTasks] Decoded list length: ${tasksList.length}');

      final List<Map<String, dynamic>> tasks = [];

      for (var taskData in tasksList) {
        if (taskData is Map<String, dynamic>) {
          // Parse TimeOfDay if it exists
          TimeOfDay? reminderTime;
          if (taskData['reminderTime'] != null) {
            final parts = taskData['reminderTime'].toString().split(':');
            if (parts.length == 2) {
              try {
                reminderTime = TimeOfDay(
                  hour: int.parse(parts[0]),
                  minute: int.parse(parts[1]),
                );
              } catch (e) {
                print('⚠️ Error parsing reminderTime: $e');
              }
            }
          }

          // IMPORTANT: Return as int timestamps, NOT DateTime objects
          tasks.add({
            'id':
                taskData['id']?.toString() ??
                DateTime.now().millisecondsSinceEpoch.toString(),
            'name': taskData['name']?.toString() ?? 'Unnamed Task',
            'priority': taskData['priority']?.toString() ?? 'Medium',
            'hasReminder': taskData['hasReminder'] ?? false,
            'isCompleted': taskData['isCompleted'] ?? false,
            // Return as int, not DateTime
            'createdAt': taskData['createdAt'] is int
                ? taskData['createdAt']
                : (taskData['createdAt'] is String
                      ? int.tryParse(taskData['createdAt']) ??
                            DateTime.now().millisecondsSinceEpoch
                      : DateTime.now().millisecondsSinceEpoch),
            'notificationId': taskData['notificationId'],
            // Return as int, not DateTime
            'taskDate': taskData['taskDate'] is int
                ? taskData['taskDate']
                : (taskData['taskDate'] is String
                      ? int.tryParse(taskData['taskDate']) ??
                            DateTime.now().millisecondsSinceEpoch
                      : DateTime.now().millisecondsSinceEpoch),
            'isRepeating': taskData['isRepeating'] ?? false,
            'repeatType': taskData['repeatType']?.toString() ?? 'none',
            // Return as int or null
            'reminderDate': taskData['reminderDate'] is int
                ? taskData['reminderDate']
                : (taskData['reminderDate'] is String
                      ? int.tryParse(taskData['reminderDate'])
                      : null),
            'reminderTime': reminderTime,
          });
        }
      }

      print('✅ [loadTasks] Successfully loaded ${tasks.length} tasks');
      return tasks;
    } catch (e) {
      print('❌ [loadTasks] Error: $e');
      return [];
    }
  }

  static Future<void> clearAllTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tasksKey);
      print('🧹 [clearAllTasks] All tasks cleared');
    } catch (e) {
      print('❌ [clearAllTasks] Error: $e');
    }
  }

  // Debug method to print all stored tasks
  static Future<void> debugPrintStoredTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? tasksJson = prefs.getString(_tasksKey);

      print('🔍 [debugPrintStoredTasks]');
      print('   Key: $_tasksKey');
      print('   JSON exists: ${tasksJson != null}');
      print('   JSON length: ${tasksJson?.length ?? 0}');

      if (tasksJson != null && tasksJson.isNotEmpty) {
        try {
          final List<dynamic> tasksList = json.decode(tasksJson);
          print('   Number of tasks: ${tasksList.length}');

          for (var i = 0; i < tasksList.length; i++) {
            final task = tasksList[i];
            print('   Task $i: $task');
          }
        } catch (e) {
          print('   Error parsing JSON: $e');
        }
      }
    } catch (e) {
      print('❌ [debugPrintStoredTasks] Error: $e');
    }
  }
}
