import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:studyapp_frontend/services/ai_subtask_service.dart';
import 'package:studyapp_frontend/screens/tasks_screen.dart';
import 'package:uuid/uuid.dart';

class SubtaskGenerationSheet extends StatefulWidget {
  final Task mainTask;
  final Function(List<Task>) onSubtasksGenerated;

  const SubtaskGenerationSheet({
    super.key,
    required this.mainTask,
    required this.onSubtasksGenerated,
  });

  @override
  _SubtaskGenerationSheetState createState() => _SubtaskGenerationSheetState();
}

class _SubtaskGenerationSheetState extends State<SubtaskGenerationSheet> {
  bool _isGenerating = false;
  bool _isManualMode = false;
  List<Map<String, dynamic>> _generatedSubtasks = [];
  final List<TextEditingController> _subtaskControllers = [];
  final TextEditingController _newManualTaskController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  void _toggleManualMode() {
    setState(() {
      _isManualMode = true;
      if (_generatedSubtasks.isEmpty) {
        _addEmptyManualSubtask();
      }
    });
  }

  void _addEmptyManualSubtask() {
    final newSubtask = {
      'name': '',
      'description': '',
      'estimated_hours': 2,
      'priority': widget.mainTask.priority,
      'scheduled_date': widget.mainTask.taskDate
          .add(Duration(days: _generatedSubtasks.length + 1))
          .toIso8601String(),
    };

    setState(() {
      _generatedSubtasks.add(newSubtask);
      _subtaskControllers.add(TextEditingController());
    });
  }

  Future<void> _startAIGeneration() async {
    setState(() => _isGenerating = true);

    try {
      final endDate = widget.mainTask.taskDate.add(Duration(days: 7));
      _generatedSubtasks = await AISubtaskService.generateSubtasks(
        mainTask: widget.mainTask.name,
        priority: widget.mainTask.priority,
        startDate: widget.mainTask.taskDate,
        endDate: endDate,
        useFallbackIfFailed: true,
      );

      // Initialize controllers for editing
      for (var subtask in _generatedSubtasks) {
        _subtaskControllers.add(TextEditingController(text: subtask['name']));
      }
    } catch (e) {
      print('Error generating subtasks: $e');

      // ✅ UPDATED: Simplified error handling
      String errorMessage = 'Failed to generate with AI';

      if (e.toString().contains('Cannot connect')) {
        errorMessage = 'Cannot connect to AI service. Check your internet.';
      } else if (e.toString().contains('timed out')) {
        errorMessage = 'Request timed out. Please try again.';
      } else if (e.toString().contains('not configured on server')) {
        errorMessage = 'AI service needs configuration on server.';
      }

      // Show error and fallback to manual mode
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$errorMessage Switching to manual mode.'),
          backgroundColor: Colors.orange,
        ),
      );

      _toggleManualMode();
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  Future<bool> _showBackendUnavailablePrompt() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text('Backend Unavailable'),
            content: Text(
              'The AI service is currently unavailable. '
              'You can still create subtasks manually.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Use Manual Mode'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Try Anyway'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _addManualSubtask() {
    setState(() {
      _generatedSubtasks.add({
        'name': _newManualTaskController.text,
        'description': '',
        'estimated_hours': 2,
        'priority': widget.mainTask.priority,
        'scheduled_date': widget.mainTask.taskDate
            .add(Duration(days: _generatedSubtasks.length + 1))
            .toIso8601String(),
      });
      _subtaskControllers.add(
        TextEditingController(text: _newManualTaskController.text),
      );
      _newManualTaskController.clear();
    });
  }

  void _removeSubtask(int index) {
    setState(() {
      _generatedSubtasks.removeAt(index);
      _subtaskControllers.removeAt(index);
    });
  }

  Future<void> _saveSubtasks() async {
    // Validate all subtasks have names
    for (int i = 0; i < _generatedSubtasks.length; i++) {
      final name = _subtaskControllers[i].text.trim();
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please fill all subtask names')),
        );
        return;
      }
      _generatedSubtasks[i]['name'] = name;
    }

    // Convert to Task objects
    final List<Task> subtasks = [];
    final uuid = Uuid();

    for (var subtaskData in _generatedSubtasks) {
      // ✅ This defines subtaskData
      try {
        // Safe date parsing
        final scheduledDateStr = subtaskData['scheduled_date']?.toString();
        DateTime taskDate;

        if (scheduledDateStr != null && scheduledDateStr.isNotEmpty) {
          // Try parsing the date
          try {
            taskDate = DateTime.parse(scheduledDateStr);
          } catch (e) {
            print('⚠️ Failed to parse date: $scheduledDateStr, using fallback');
            // Fallback: Use main task date + offset
            final index = subtasks.length;
            taskDate = widget.mainTask.taskDate.add(Duration(days: index + 1));
          }
        } else {
          // No date provided, use calculated date
          final index = subtasks.length;
          taskDate = widget.mainTask.taskDate.add(Duration(days: index + 1));
        }

        final subtask = Task(
          id: uuid.v4(),
          name: subtaskData['name'].toString(), // ✅ Now subtaskData is defined
          priority:
              subtaskData['priority']?.toString() ?? widget.mainTask.priority,
          hasReminder: false,
          isCompleted: false,
          createdAt: DateTime.now(),
          taskDate: taskDate,
          isRepeating: false,
          repeatType: 'none',
          isSubtask: true,
          parentTaskId: widget.mainTask.id,
        );

        subtasks.add(subtask);
      } catch (e) {
        print('❌ Error creating subtask: $e');
        // Continue with other subtasks
      }
    }

    if (subtasks.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No valid subtasks to save')));
      return;
    }

    // Update parent task with subtask IDs
    widget.mainTask.subtaskIds.addAll(subtasks.map((t) => t.id));

    // Callback with generated subtasks
    widget.onSubtasksGenerated(subtasks);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${subtasks.length} subtasks successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _skipSubtasks() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Break Down Task',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(icon: Icon(Icons.close), onPressed: _skipSubtasks),
            ],
          ),
          SizedBox(height: 10),

          // Main task info
          Card(
            child: ListTile(
              leading: Icon(Icons.task, color: Colors.blue),
              title: Text(widget.mainTask.name),
              subtitle: Text(
                'Due: ${DateFormat('MMM dd, yyyy').format(widget.mainTask.taskDate)}',
              ),
            ),
          ),
          SizedBox(height: 20),

          if (_isGenerating)
            Center(
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Generating subtasks with AI...'),
                ],
              ),
            )
          else if (_generatedSubtasks.isEmpty && !_isManualMode)
            // Initial prompt with 3 options
            Column(
              children: [
                Text(
                  'Break this task into subtasks?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 8),
                Text(
                  'This can help you plan and complete it more efficiently',
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),

                // Three option buttons
                Column(
                  children: [
                    // AI Generation Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _startAIGeneration,
                        icon: Icon(Icons.auto_awesome, size: 20),
                        label: Text('Generate with AI'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),

                    // Manual Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _toggleManualMode,
                        icon: Icon(Icons.add, size: 20),
                        label: Text('Add Subtasks Manually'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
            // Subtask List (either AI-generated or manual)
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isManualMode
                          ? 'Manual Subtasks'
                          : 'AI Generated Subtasks',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!_isManualMode)
                      TextButton.icon(
                        onPressed: _toggleManualMode,
                        icon: Icon(Icons.edit, size: 16),
                        label: Text('Edit manually'),
                      ),
                  ],
                ),
                SizedBox(height: 16),

                // Subtask list
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _generatedSubtasks.length,
                    itemBuilder: (context, index) {
                      final subtask = _generatedSubtasks[index];
                      return Card(
                        margin: EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue[100],
                            foregroundColor: Colors.blue,
                            child: Text('${index + 1}'),
                          ),
                          title: _isManualMode
                              ? TextField(
                                  controller: _subtaskControllers[index],
                                  decoration: InputDecoration(
                                    hintText: 'Enter subtask name',
                                    border: InputBorder.none,
                                  ),
                                )
                              : Text(_subtaskControllers[index].text),
                          subtitle: Text(
                            DateFormat('MMM dd').format(
                              DateTime.parse(
                                subtask['scheduled_date'].toString(),
                              ),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(
                                  '${subtask['estimated_hours']?.toString() ?? '2'}h',
                                ),
                                backgroundColor: Colors.green[50],
                              ),
                              IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _removeSubtask(index),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (_isManualMode)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newManualTaskController,
                            decoration: InputDecoration(
                              hintText: 'Enter new subtask name',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            onSubmitted: (_) => _addManualSubtask(),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (_newManualTaskController.text.isNotEmpty) {
                              _addManualSubtask();
                            }
                          },
                          child: Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),

                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saveSubtasks,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[700],
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text('Save All Subtasks'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    for (var controller in _subtaskControllers) {
      controller.dispose();
    }
    _newManualTaskController.dispose();
    super.dispose();
  }
}
