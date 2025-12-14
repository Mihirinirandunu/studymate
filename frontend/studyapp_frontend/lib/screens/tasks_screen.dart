import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyapp_frontend/services/notification_service.dart';
import 'package:studyapp_frontend/services/task_storage_service.dart';
import 'package:table_calendar/table_calendar.dart';

class Task {
  String id;
  String name;
  String priority;
  bool hasReminder;
  DateTime? reminderDate;
  TimeOfDay? reminderTime;
  bool isCompleted;
  DateTime createdAt;
  DateTime taskDate; // Date when task should be done
  bool isRepeating; // Daily repeating
  String repeatType; // 'none', 'daily', 'weekly', 'monthly'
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
    required this.taskDate,
    this.isRepeating = false,
    this.repeatType = 'none',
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'priority': priority,
      'hasReminder': hasReminder,
      'reminderDate': reminderDate?.millisecondsSinceEpoch,
      'reminderTime': reminderTime != null
          ? '${reminderTime!.hour}:${reminderTime!.minute}'
          : null,
      'isCompleted': isCompleted,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'taskDate': taskDate.millisecondsSinceEpoch,
      'isRepeating': isRepeating,
      'repeatType': repeatType,
      'notificationId': notificationId,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    TimeOfDay? reminderTime;

    // Handle different cases for reminderTime
    if (map['reminderTime'] != null) {
      if (map['reminderTime'] is TimeOfDay) {
        // Already a TimeOfDay object
        reminderTime = map['reminderTime'] as TimeOfDay;
      } else if (map['reminderTime'] is String) {
        // Parse from string format "HH:MM"
        final parts = map['reminderTime'].split(':');
        if (parts.length == 2) {
          reminderTime = TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );
        }
      }
    }

    // Parse dates - handle both int (milliseconds) and DateTime objects
    DateTime? parseDate(dynamic dateValue) {
      if (dateValue == null) return null;
      if (dateValue is DateTime) return dateValue;
      if (dateValue is int)
        return DateTime.fromMillisecondsSinceEpoch(dateValue);
      if (dateValue is String) {
        try {
          return DateTime.parse(dateValue);
        } catch (e) {
          return null;
        }
      }
      return null;
    }

    return Task(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: map['name'] ?? 'Unnamed Task',
      priority: map['priority'] ?? 'Medium',
      hasReminder: map['hasReminder'] ?? false,
      reminderDate: map['reminderDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['reminderDate'])
          : null,
      reminderTime: reminderTime,
      isCompleted: map['isCompleted'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      taskDate: map['taskDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['taskDate'])
          : DateTime.now(),
      isRepeating: map['isRepeating'] ?? false,
      repeatType: map['repeatType'] ?? 'none',
      notificationId: map['notificationId'],
    );
  }
}

class TasksScreen extends StatefulWidget {
  @override
  _TasksScreenState createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  int _currentIndex = 0;
  List<Task> _tasks = [];
  String _currentFilter = 'Today';
  final List<String> _filters = ['Today', 'This Week', 'This Month', 'All'];
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime _firstDay = DateTime.now().subtract(Duration(days: 365));
  DateTime _lastDay = DateTime.now().add(Duration(days: 365));
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    print('🚀 [TasksScreen] initState called');
    _selectedDay = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTasks();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    print('🔄 [TasksScreen] didChangeDependencies called');

    // Listen to route changes
    ModalRoute? route = ModalRoute.of(context);
    if (route != null) {
      route.addScopedWillPopCallback(() {
        print('🔙 [TasksScreen] Will pop - saving state');
        return Future.value(true);
      });
    }
  }

  @override
  void activate() {
    super.activate();
    print('🎯 [TasksScreen] activate called - refreshing tasks');
    _refreshTasks();
  }

  Future<void> _refreshTasks() async {
    print('🔄 [TasksScreen] _refreshTasks called');
    if (!_isLoading) {
      setState(() {
        _isLoading = true;
      });
      await _loadTasks();
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Task> get _filteredTasks {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekEnd = weekStart.add(Duration(days: 6));
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);

    switch (_currentFilter) {
      case 'Today':
        return _tasks.where((task) {
          final taskDay = DateTime(
            task.taskDate.year,
            task.taskDate.month,
            task.taskDate.day,
          );
          return taskDay == today;
        }).toList();
      case 'This Week':
        return _tasks.where((task) {
          final taskDay = DateTime(
            task.taskDate.year,
            task.taskDate.month,
            task.taskDate.day,
          );
          return taskDay.isAfter(weekStart.subtract(Duration(days: 1))) &&
              taskDay.isBefore(weekEnd.add(Duration(days: 1)));
        }).toList();
      case 'This Month':
        return _tasks.where((task) {
          final taskDay = DateTime(
            task.taskDate.year,
            task.taskDate.month,
            task.taskDate.day,
          );
          return taskDay.isAfter(monthStart.subtract(Duration(days: 1))) &&
              taskDay.isBefore(monthEnd.add(Duration(days: 1)));
        }).toList();
      default:
        return _tasks;
    }
  }

  List<Task> get _selectedDayTasks {
    if (_selectedDay == null) return [];
    final selectedDate = DateTime(
      _selectedDay!.year,
      _selectedDay!.month,
      _selectedDay!.day,
    );
    return _tasks.where((task) {
      final taskDate = DateTime(
        task.taskDate.year,
        task.taskDate.month,
        task.taskDate.day,
      );
      return taskDate == selectedDate;
    }).toList();
  }

  List<Task> get _upcomingTasks {
    final now = DateTime.now();
    return _tasks
        .where((task) => !task.isCompleted && task.taskDate.isAfter(now))
        .toList()
      ..sort((a, b) => a.taskDate.compareTo(b.taskDate));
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
        _tasks = savedTasks.map((taskData) => Task.fromMap(taskData)).toList();
      });
      print('✅ Loaded ${_tasks.length} tasks');
    } catch (e) {
      print('❌ Error in _loadTasks: $e');
      setState(() {
        _tasks = [];
      });
    }
  }

  void _deleteTask(String taskId) async {
    final task = _tasks.firstWhere((task) => task.id == taskId);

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
    print('💾 [TasksScreen] _saveTasks called with ${_tasks.length} tasks');
    if (_tasks.isEmpty) {
      print('⚠️ [TasksScreen] No tasks to save');
      return;
    }
    try {
      final tasksData = _tasks.map((task) => task.toMap()).toList();
      await TaskStorageService.saveTasks(tasksData);
      print('✅ [TasksScreen] Tasks saved successfully');
    } catch (e) {
      print('❌ [TasksScreen] Error saving tasks: $e');
    }
  }

  void _addNewTask(Task newTask) {
    print('🟢 _addNewTask called, tasks before: ${_tasks.length}');
    setState(() {
      _tasks.add(newTask);
      _tasks.sort((a, b) => a.taskDate.compareTo(b.taskDate));
    });
    _saveTasks();
    print('🟢 _addNewTask completed, tasks after: ${_tasks.length}');
  }

  void _showAddTaskBottomSheet({DateTime? initialDate}) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskBottomSheet(
        onTaskAdded: _addNewTask,
        initialDate: initialDate ?? _selectedDay ?? DateTime.now(),
      ),
    );
    if (result == true) {
      _loadTasks(); // Force reload
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Schedule'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              size: 20,
              color: Colors.grey,
            ),
            onPressed: () => _showAddTaskBottomSheet(),
          ),
        ],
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
              children: [_buildTab('Calendar', 0), _buildTab('Tasks', 1)],
            ),
          ),

          // Content Area
          Expanded(
            child: _currentIndex == 0 ? _buildCalendarTab() : _buildTasksTab(),
          ),
        ],
      ),

      // In your TasksScreen, add a test button in AppBar actions or FAB
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () async {
              print('🔔 Testing scheduled notification (10 seconds)...');
              await NotificationService.scheduleTaskReminder(
                id: DateTime.now().millisecondsSinceEpoch % 100000,
                title: 'Test Scheduled Notification',
                body: 'This notification was scheduled 10 seconds ago',
                scheduledDate: DateTime.now().add(Duration(seconds: 10)),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Notification scheduled for 10 seconds from now!',
                  ),
                ),
              );
            },
            backgroundColor: Colors.green,
            heroTag: 'test_scheduled',
            child: Icon(Icons.timer),
          ),
          SizedBox(height: 16),
          FloatingActionButton(
            onPressed: _showAddTaskBottomSheet,
            backgroundColor: const Color.fromARGB(255, 180, 213, 247),
            heroTag: 'add_task',
            child: HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              color: Colors.black,
            ),
          ),
        ],
      ),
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

  Widget _buildCalendarTab() {
    return Column(
      children: [
        // Calendar
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: TableCalendar(
            firstDay: _firstDay,
            lastDay: _lastDay,
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            selectedDayPredicate: (day) {
              return isSameDay(_selectedDay, day);
            },
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, date, events) {
                final dayTasks = _tasks.where((task) {
                  final taskDate = DateTime(
                    task.taskDate.year,
                    task.taskDate.month,
                    task.taskDate.day,
                  );
                  final currentDate = DateTime(date.year, date.month, date.day);
                  return taskDate == currentDate;
                }).toList();

                if (dayTasks.isNotEmpty) {
                  final completedCount = dayTasks
                      .where((task) => task.isCompleted)
                      .length;
                  final totalCount = dayTasks.length;

                  return Container(
                    margin: const EdgeInsets.only(top: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: completedCount == totalCount
                                ? Colors.green
                                : Colors.blue,
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: 2),
                        Text(
                          '$totalCount',
                          style: TextStyle(
                            fontSize: 10,
                            color: completedCount == totalCount
                                ? Colors.green
                                : Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return SizedBox.shrink();
              },
            ),
          ),
        ),

        // Selected Date Header
        Container(
          padding: EdgeInsets.all(16),
          color: Colors.grey[50],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedDay != null
                    ? DateFormat('EEEE, MMMM d, yyyy').format(_selectedDay!)
                    : 'Select a date',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () =>
                    _showAddTaskBottomSheet(initialDate: _selectedDay),
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedAdd01,
                  size: 16,
                  color: Colors.black,
                ),
                label: Text('Add Task'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        // Tasks for Selected Date
        Expanded(
          child: _selectedDayTasks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedTask01,
                        size: 64,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'No tasks for this date',
                        style: TextStyle(fontSize: 18, color: Colors.grey[500]),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Tap "Add Task" to schedule something',
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: _selectedDayTasks.length,
                  itemBuilder: (context, index) {
                    final task = _selectedDayTasks[index];
                    return _buildTaskItem(task);
                  },
                ),
        ),
      ],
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

        // Upcoming Tasks Header
        if (_upcomingTasks.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedClock01,
                  color: Colors.blue,
                ),
                SizedBox(width: 8),
                Text(
                  'Upcoming Tasks',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
          ),

          // Upcoming Tasks
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: _upcomingTasks.length,
              itemBuilder: (context, index) {
                final task = _upcomingTasks[index];
                return _buildTaskItem(task, showDate: true);
              },
            ),
          ),
        ] else ...[
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedTask01,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No tasks found',
                    style: TextStyle(fontSize: 18, color: Colors.grey[500]),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _currentFilter == 'All'
                        ? 'Add your first task using the + button!'
                        : 'No ${_currentFilter.toLowerCase()} tasks',
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTaskItem(Task task, {bool showDate = false}) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          onChanged: (bool? value) {
            _toggleTaskCompletion(task.id);
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.name,
              style: TextStyle(
                fontSize: 16,
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                color: task.isCompleted ? Colors.grey : Colors.black,
              ),
            ),
            if (showDate) ...[
              SizedBox(height: 4),
              Text(
                DateFormat('MMM dd, yyyy').format(task.taskDate),
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ],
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
                if (task.isRepeating) ...[
                  SizedBox(width: 8),
                  Icon(Icons.repeat, size: 16, color: Colors.green),
                  SizedBox(width: 4),
                  Text(
                    'Repeating',
                    style: TextStyle(fontSize: 12, color: Colors.green),
                  ),
                ],
              ],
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
}

class AddTaskBottomSheet extends StatefulWidget {
  final Function(Task) onTaskAdded;
  final DateTime initialDate;

  const AddTaskBottomSheet({
    Key? key,
    required this.onTaskAdded,
    required this.initialDate,
  }) : super(key: key);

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
  bool _isRepeating = false;
  String _repeatType = 'daily';
  final List<String> _repeatTypes = ['daily', 'weekly', 'monthly'];

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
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

  Future<void> _addTask() async {
    if (_taskNameController.text.isNotEmpty && _selectedDate != null) {
      final newTask = Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _taskNameController.text,
        priority: _priority,
        hasReminder: _isReminderEnabled,
        reminderDate: _isReminderEnabled ? _selectedDate : null,
        reminderTime: _isReminderEnabled ? _selectedTime : null,
        createdAt: DateTime.now(),
        taskDate: _selectedDate!,
        isRepeating: _isRepeating,
        repeatType: _isRepeating ? _repeatType : 'none',
      );

      // Schedule notification if reminder is enabled
      if (_isReminderEnabled && _selectedTime != null) {
        // Create the exact date and time
        final scheduledDateTime = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime!.hour,
          _selectedTime!.minute,
          0,
        );
        print('🔔 Attempting to schedule notification...');
        print('🔔 Original time: $scheduledDateTime');
        print('🔔 Current time: ${DateTime.now()}');

        print('🔔 Scheduled datetime: $scheduledDateTime');
        print('🔔 Current datetime: ${DateTime.now()}');

        DateTime finalDateTime = scheduledDateTime;
        if (scheduledDateTime.isBefore(DateTime.now())) {
          print('⚠️ Time is in the past, adding 1 minute');
          finalDateTime = DateTime.now().add(Duration(minutes: 1));
          print('⚠️ New scheduled time: $finalDateTime');
        }

        final notificationId = DateTime.now().millisecondsSinceEpoch % 100000;

        try {
          await NotificationService.scheduleTaskReminder(
            id: notificationId,
            title: 'Task Reminder: ${_taskNameController.text}',
            body: 'Time to work on: ${_taskNameController.text}',
            scheduledDate: finalDateTime,
            payload: newTask.id,
          );

          newTask.notificationId = notificationId;
          print(
            '✅ Notification scheduled with ID: $notificationId for $finalDateTime',
          );
        } catch (e) {
          print('🔴 Notification scheduling failed: $e');
          // Show immediate notification as fallback
          await NotificationService.showImmediateNotification(
            title: 'Task Created: ${_taskNameController.text}',
            body: 'Task was created but notification failed',
          );
        }
      }
      widget.onTaskAdded(newTask);
      // Show immediate confirmation
      await NotificationService.showImmediateNotification(
        title: 'Task Added',
        body: '${_taskNameController.text} was added successfully!',
      );

      Navigator.pop(context, true);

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
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedRemove01,
                    size: 20,
                    color: Colors.black,
                  ),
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

            // Task Date
            ListTile(
              leading: HugeIcon(
                icon: HugeIcons.strokeRoundedCalendarAdd01,
                size: 20,
                color: Colors.black,
              ),
              title: Text('Task Date'),
              subtitle: Text(
                _selectedDate != null
                    ? DateFormat('MMM dd, yyyy').format(_selectedDate!)
                    : 'Select date',
              ),
              trailing: HugeIcon(
                icon: HugeIcons.strokeRoundedArrowTurnForward,
                size: 20,
                color: Colors.black,
              ),
              onTap: _selectDate,
              tileColor: Colors.grey[50],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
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

            // Repeat Task
            Row(
              children: [
                Text(
                  'Repeat Task',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                Spacer(),
                Switch(
                  value: _isRepeating,
                  onChanged: (bool value) {
                    setState(() {
                      _isRepeating = value;
                    });
                  },
                ),
              ],
            ),
            SizedBox(height: 8),

            if (_isRepeating) ...[
              DropdownButtonFormField<String>(
                value: _repeatType,
                items: _repeatTypes.map((String type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type[0].toUpperCase() + type.substring(1)),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _repeatType = newValue!;
                  });
                },
                decoration: InputDecoration(
                  labelText: 'Repeat',
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 16),
            ],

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

            // Time Picker for Reminder
            if (_isReminderEnabled) ...[
              ListTile(
                leading: HugeIcon(
                  icon: HugeIcons.strokeRoundedDigitalClock,
                  size: 20,
                  color: Colors.black,
                ),
                title: Text('Reminder Time'),
                subtitle: Text(
                  _selectedTime != null
                      ? _selectedTime!.format(context)
                      : 'Select time',
                ),
                trailing: HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowTurnForward,
                  size: 20,
                  color: Colors.black,
                ),
                onTap: _selectTime,
                tileColor: Colors.grey[50],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              SizedBox(height: 8),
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
                  foregroundColor: Colors.white,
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
