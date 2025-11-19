import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyapp_frontend/screens/minimal_timer.dart';
import 'package:studyapp_frontend/services/notification_service.dart';
import 'package:studyapp_frontend/services/task_storage_service.dart';
import '../widgets/study_timer_widget.dart';

class Task {
  String id;
  String name;
  String priority;
  bool hasReminder;
  DateTime? reminderDate;
  TimeOfDay? reminderTime;
  bool isCompleted;
  DateTime createdAt;
  int? notificationId;

  Task({
    required this.id,
    required this.name,
    required this.priority,
    this.hasReminder = false,
    this.reminderDate,
    this.reminderTime,
    this.isCompleted = false,
    required this.createdAt,
    this.notificationId,
  });

  String getFormattedReminder() {
    if (hasReminder && reminderDate != null && reminderTime != null) {
      final DateTime fullDateTime = DateTime(
        reminderDate!.year,
        reminderDate!.month,
        reminderDate!.day,
        reminderTime!.hour,
        reminderTime!.minute,
      );
      return DateFormat('MMM dd, yyyy • hh:mm a').format(fullDateTime);
    }
    return 'No reminder';
  }

  Color getPriorityColor() {
    switch (priority) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

class PlannerScreen extends StatefulWidget {
  @override
  _PlannerScreenState createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  List<Task> _tasks = [];
  int _currentIndex = 0;
  String _currentFilter = 'All';
  final List<String> _filters = ['All', 'Pending', 'Completed'];
  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  List<Task> get _filteredTasks {
    switch (_currentFilter) {
      case 'Pending':
        return _tasks.where((task) => !task.isCompleted).toList();
      case 'Completed':
        return _tasks.where((task) => task.isCompleted).toList();
      default:
        return _tasks;
    }
  }

  void _toggleTaskCompletion(String taskId) {
    setState(() {
      final task = _tasks.firstWhere((task) => task.id == taskId);
      task.isCompleted = !task.isCompleted;
    });
    _saveTasks();
  }

  Future<void> _loadTasks() async {
    print('🔄 Loading tasks from storage...');
    try {
      final savedTasks = await TaskStorageService.loadTasks();
      setState(() {
        _tasks = savedTasks
            .map(
              (taskData) => Task(
                id:
                    taskData['id'] ??
                    DateTime.now().millisecondsSinceEpoch.toString(),
                name: taskData['name'] ?? 'Unnamed Task',
                priority: taskData['priority'] ?? 'Medium',
                hasReminder: taskData['hasReminder'] ?? false,
                reminderDate: null,
                reminderTime: null,
                isCompleted: taskData['isCompleted'] ?? false,
                createdAt: taskData['createdAt'] ?? DateTime.now(),
                notificationId: taskData['notificationId'],
              ),
            )
            .toList();
      });
      print('✅ Loaded ${_tasks.length} tasks');
    } catch (e) {
      print('❌ Error in _loadTasks: $e');
      setState(() {
        _tasks = []; // Start fresh if loading fails
      });
    }
  }

  void _deleteTask(String taskId) async {
    final task = _tasks.firstWhere((task) => task.id == taskId);

    // Cancel notification if exists
    if (task.notificationId != null) {
      await NotificationService.cancelReminder(task.notificationId!);
    }

    setState(() {
      _tasks.removeWhere((task) => task.id == taskId);
    });
    _saveTasks();

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Task deleted')));
  }

  Future<void> _saveTasks() async {
    final tasksData = _tasks
        .map(
          (task) => {
            'id': task.id,
            'name': task.name,
            'priority': task.priority,
            'hasReminder': task.hasReminder,
            'reminderDate': task.reminderDate,
            'reminderTime': task.reminderTime,
            'isCompleted': task.isCompleted,
            'createdAt': task.createdAt,
            'notificationId': task.notificationId,
          },
        )
        .toList();

    await TaskStorageService.saveTasks(tasksData);
  }

  void _addNewTask(Task newTask) {
    print('🟢 _addNewTask called, tasks before: ${_tasks.length}');
    setState(() {
      _tasks.add(newTask);
      // Sort tasks by creation date (newest first)
      _tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
    _saveTasks();
    print('🟢 _addNewTask completed, tasks after: ${_tasks.length}');
  }

  void _showAddTaskBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskBottomSheet(onTaskAdded: _addNewTask),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Planner'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Top Navigation Tabs
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                _buildTab('My tasks', 0),
                _buildTab('Study Timer', 1),
                _buildTab('Activity', 2),
              ],
            ),
          ),

          // Content Area
          Expanded(
            child: _currentIndex == 0
                ? _buildTasksTab()
                : _currentIndex == 1
                ? _buildStudyTimerTab()
                : _buildActivityTab(),
          ),
        ],
      ),
      // Floating Action Button for adding tasks
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _showAddTaskBottomSheet,
              child: Icon(Icons.add),
              backgroundColor: Colors.blue[700],
            )
          : null,
    );
  }

  Widget _buildTab(String title, int index) {
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentIndex = index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: _currentIndex == index
                    ? Colors.blue[700]!
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: _currentIndex == index
                    ? Colors.blue[700]!
                    : Colors.grey[600],
                fontWeight: _currentIndex == index
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTasksTab() {
    return Column(
      children: [
        // Filter Chips
        Container(
          padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          color: Colors.grey[50],
          child: Row(
            children: _filters.map((filter) {
              return Padding(
                padding: EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(filter),
                  selected: _currentFilter == filter,
                  onSelected: (bool selected) {
                    setState(() {
                      _currentFilter = filter;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),

        // Task List
        Expanded(
          child: _filteredTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.task, size: 64, color: Colors.grey[300]),
                      SizedBox(height: 16),
                      Text(
                        'No tasks found',
                        style: TextStyle(fontSize: 18, color: Colors.grey[500]),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _currentFilter == 'All'
                            ? 'Tap the + button to add your first task!'
                            : 'No ${_currentFilter.toLowerCase()} tasks',
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: _filteredTasks.length,
                  itemBuilder: (context, index) {
                    final task = _filteredTasks[index];
                    return _buildTaskItem(task);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTaskItem(Task task) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (bool? value) {
            _toggleTaskCompletion(task.id);
          },
        ),
        title: Text(
          task.name,
          style: TextStyle(
            fontSize: 16,
            decoration: task.isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: task.isCompleted ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: task.getPriorityColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: task.getPriorityColor().withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    task.priority,
                    style: TextStyle(
                      fontSize: 12,
                      color: task.getPriorityColor(),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (task.hasReminder) ...[
                  SizedBox(width: 8),
                  Icon(Icons.notifications, size: 16, color: Colors.blue),
                  SizedBox(width: 4),
                  Text(
                    'Reminder set',
                    style: TextStyle(fontSize: 12, color: Colors.blue),
                  ),
                ],
              ],
            ),
            if (task.hasReminder && task.reminderDate != null)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  task.getFormattedReminder(),
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete, color: Colors.red),
          onPressed: () => _deleteTask(task.id),
        ),
      ),
    );
  }

  Widget _buildStudyTimerTab() {
    print("🔄 Study Timer Tab called!");

    return Column(children: [WorkingTimerV3()]);
  }

  Widget _buildSafeTimerWidget() {
    try {
      print("🔄 Attempting to load StudyTimerWidget...");
      return StudyTimerWidget(); // or SimpleStudyTimer()
    } catch (e, stackTrace) {
      print("❌ ERROR in StudyTimerWidget: $e");
      print("Stack trace: $stackTrace");

      return Container(
        color: Colors.red[50],
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 50),
            SizedBox(height: 16),
            Text(
              'Widget Error:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            SizedBox(height: 8),
            Text(
              e.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red[700]),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                // Force reload
                setState(() {});
              },
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildActivityTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'Activity Reports',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Feature coming soon...',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

// Add Task Bottom Sheet
class AddTaskBottomSheet extends StatefulWidget {
  final Function(Task) onTaskAdded;

  const AddTaskBottomSheet({Key? key, required this.onTaskAdded})
    : super(key: key);

  @override
  _AddTaskBottomSheetState createState() => _AddTaskBottomSheetState();
}

class _AddTaskBottomSheetState extends State<AddTaskBottomSheet> {
  final TextEditingController _taskNameController = TextEditingController();
  bool _isReminderEnabled = false;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _priority = 'Medium';
  final List<String> _priorities = ['Low', 'Medium', 'High'];

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  String _getFormattedDateTime() {
    if (_selectedDate != null && _selectedTime != null) {
      final DateTime fullDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );
      return DateFormat('MMM dd, yyyy • hh:mm a').format(fullDateTime);
    } else if (_selectedDate != null) {
      return DateFormat('MMM dd, yyyy').format(_selectedDate!);
    } else if (_selectedTime != null) {
      return _selectedTime!.format(context);
    }
    return 'Not set';
  }

  Future<void> _addTask() async {
    if (_taskNameController.text.isNotEmpty) {
      print('🟢 Creating new task: ${_taskNameController.text}');

      final newTask = Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _taskNameController.text,
        priority: _priority,
        hasReminder: _isReminderEnabled,
        reminderDate: _isReminderEnabled ? _selectedDate : null,
        reminderTime: _isReminderEnabled ? _selectedTime : null,
        createdAt: DateTime.now(),
      );
      // SCHEDULE NOTIFICATION if reminder is enabled
      if (_isReminderEnabled &&
          _selectedDate != null &&
          _selectedTime != null) {
        print('🟢 Testing immediate notification');

        final DateTime scheduledDateTime = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime!.hour,
          _selectedTime!.minute,
        );

        // ADD 1 MINUTE BUFFER to ensure it's in the future
        final DateTime scheduledDateTimeWithBuffer = scheduledDateTime.add(
          Duration(minutes: 1),
        );

        print('🟢 Original time: $scheduledDateTime');
        print('🟢 Time with buffer: $scheduledDateTimeWithBuffer');

        try {
          // Show immediate notification first
          await NotificationService.scheduleTaskReminder(
            id: DateTime.now().millisecondsSinceEpoch % 100000,
            title: 'Task Created',
            body: 'Task "${_taskNameController.text}" was created',
            scheduledDate: DateTime.now(),
          );
          // Store that reminder is set (without scheduling for now)
          newTask.notificationId =
              DateTime.now().millisecondsSinceEpoch % 100000;
        } catch (e) {
          print('🔴 Notification error: $e');
        }
      }
      print('🟢 Calling onTaskAdded callback');
      widget.onTaskAdded(newTask);
      Navigator.pop(context);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Task added successfully!')));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please enter a task name')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Add New Task',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(height: 20),

            // Task Name
            TextField(
              controller: _taskNameController,
              decoration: InputDecoration(
                labelText: 'Task Name',
                border: OutlineInputBorder(),
                hintText: 'Enter task name...',
              ),
              autofocus: true,
            ),
            SizedBox(height: 16),

            // Priority
            Text('Priority', style: TextStyle(fontWeight: FontWeight.w500)),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _priority,
              items: _priorities.map((String priority) {
                return DropdownMenuItem<String>(
                  value: priority,
                  child: Text(priority),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _priority = newValue!;
                });
              },
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Select priority',
              ),
            ),
            SizedBox(height: 16),

            // Set Reminder Toggle
            Row(
              children: [
                Text(
                  'Set Reminder',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                Spacer(),
                Switch(
                  value: _isReminderEnabled,
                  onChanged: (bool value) {
                    setState(() {
                      _isReminderEnabled = value;
                    });
                  },
                ),
              ],
            ),
            SizedBox(height: 8),

            // Date and Time Pickers
            if (_isReminderEnabled) ...[
              Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.calendar_today,
                      color: Colors.blue[700],
                    ),
                    title: Text('Select Date'),
                    subtitle: Text(
                      _selectedDate != null
                          ? DateFormat('MMM dd, yyyy').format(_selectedDate!)
                          : 'No date selected',
                    ),
                    trailing: Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: _selectDate,
                    tileColor: Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SizedBox(height: 8),

                  ListTile(
                    leading: Icon(Icons.access_time, color: Colors.blue[700]),
                    title: Text('Select Time'),
                    subtitle: Text(
                      _selectedTime != null
                          ? _selectedTime!.format(context)
                          : 'No time selected',
                    ),
                    trailing: Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: _selectTime,
                    tileColor: Colors.grey[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  SizedBox(height: 8),

                  if (_selectedDate != null || _selectedTime != null)
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[100]!),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notifications_active,
                            color: Colors.blue[700],
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Reminder: ${_getFormattedDateTime()}',
                              style: TextStyle(
                                color: Colors.blue[800],
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],

            SizedBox(height: 24),

            // Add Task Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _addTask,
                child: Text('Add Task', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: Colors.blue[700],
                ),
              ),
            ),
            SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _taskNameController.dispose();
    super.dispose();
  }
}
