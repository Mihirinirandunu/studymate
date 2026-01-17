                                                                                        import 'package:flutter/material.dart';import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyapp_frontend/components/subtask_generation_sheet.dart';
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
  bool isSubtask;
  String? parentTaskId;
  List<String> subtaskIds;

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

    this.isSubtask = false,
    this.parentTaskId,
    List<String>? subtaskIds,
  }) : subtaskIds = subtaskIds ?? [];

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

      'isSubtask': isSubtask,
      'parentTaskId': parentTaskId,
      'subtaskIds': subtaskIds,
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
      if (dateValue is int) {
        return DateTime.fromMillisecondsSinceEpoch(dateValue);
      }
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

      isSubtask: map['isSubtask'] ?? false,
      parentTaskId: map['parentTaskId'],
      subtaskIds: List<String>.from(map['subtaskIds'] ?? []),
    );
  }
}

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  _TasksScreenState createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  int _currentIndex = 0;
  List<Task> _tasks = [];
  String _currentFilter = 'Today';
  final List<String> _filters = ['Today', 'This Week', 'This Month', 'All'];
  CalendarFormat _calendarFormat = CalendarFormat.month;
  final List<CalendarFormat> _availableFormats = [
    CalendarFormat.month,
    CalendarFormat.twoWeeks,
    CalendarFormat.week,
  ];
  String _getFormatName(CalendarFormat format) {
    switch (format) {
      case CalendarFormat.month:
        return 'Month';
      case CalendarFormat.twoWeeks:
        return '2 Weeks';
      case CalendarFormat.week:
        return 'Week';
      default:
        return 'Month';
    }
  }

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  final DateTime _firstDay = DateTime.now().subtract(Duration(days: 365));
  final DateTime _lastDay = DateTime.now().add(Duration(days: 365));
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    print('🚀 [TasksScreen] initState called');

    NotificationService.debugTimezoneInfo();

    _selectedDay = DateTime.now();
    _initializeNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTasks();
    });
  }

  Future<void> _initializeNotifications() async {
    try {
      await NotificationService.initialize();
      print('✅ Notification service initialized');
    } catch (e) {
      print('❌ Error initializing notifications: $e');
    }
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

  Future<void> _rescheduleAllNotifications() async {
    print('🔄 Checking for tasks with notifications...');

    final now = DateTime.now();

    for (final task in _tasks) {
      // Using _tasks from class scope
      if (task.hasReminder &&
          task.reminderDate != null &&
          task.reminderTime != null &&
          task.notificationId != null) {
        // Recreate the scheduled time
        final scheduledDateTime = DateTime(
          task.reminderDate!.year,
          task.reminderDate!.month,
          task.reminderDate!.day,
          task.reminderTime!.hour,
          task.reminderTime!.minute,
          0,
        );

        // Skip past notifications (older than 1 hour)
        if (scheduledDateTime.isBefore(
          now.subtract(const Duration(hours: 1)),
        )) {
          print('⏭️ Skipping past notification for task: ${task.name}');
          print('⏭️ Scheduled time was: $scheduledDateTime');
          continue;
        }

        print('🔄 Rescheduling notification for task: ${task.name}');
        print('🔄 Original notification ID: ${task.notificationId}');
        print('🔄 Scheduled time: $scheduledDateTime');

        try {
          await NotificationService.scheduleTaskReminder(
            id: task.notificationId!,
            title: 'Task Reminder: ${task.name}',
            body: 'Time to work on: ${task.name}',
            scheduledDate: scheduledDateTime,
            payload: task.id,
          );
          print('✅ Rescheduled notification for: ${task.name}');
        } catch (e) {
          print('❌ Failed to reschedule for ${task.name}: $e');
        }
      }
    }
  }

  Future<void> _loadTasks() async {
    print('🔄 Loading tasks from storage...');
    try {
      final savedTasks = await TaskStorageService.loadTasks();
      setState(() {
        _tasks = savedTasks.map((taskData) => Task.fromMap(taskData)).toList();
      });
      print('✅ Loaded ${_tasks.length} tasks');

      await _rescheduleAllNotifications();
    } catch (e) {
      print('❌ Error in _loadTasks: $e');
      setState(() {
        _tasks = [];
      });
    }
  }

  void _deleteTask(String taskId) async {
    final task = _tasks.firstWhere((task) => task.id == taskId);

    // Cancel notification if exists
    if (task.notificationId != null) {
      print('🗑️ Cancelling notification ID: ${task.notificationId}');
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {});
    });
    _showSubtaskPrompt(newTask);
  }

  void _showSubtaskPrompt(Task mainTask) {
    // Only show for non-subtasks and larger tasks
    if (!mainTask.isSubtask && mainTask.name.length > 10) {
      Future.delayed(Duration(milliseconds: 500), () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) => SubtaskGenerationSheet(
            mainTask: mainTask,
            onSubtasksGenerated: (List<Task> subtasks) {
              // Add all subtasks
              setState(() {
                _tasks.addAll(subtasks);
                _tasks.sort((a, b) => a.taskDate.compareTo(b.taskDate));
              });
              _saveTasks();

              // Show confirmation
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Added ${subtasks.length} subtasks'),
                  action: SnackBarAction(
                    label: 'View',
                    onPressed: () {
                      // Optionally navigate to calendar or task list
                    },
                  ),
                ),
              );
            },
          ),
        );
      });
    }
  }

  void _showAddTaskBottomSheet({DateTime? initialDate}) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddTaskBottomSheet(
        onTaskAdded: _addNewTask,
        initialDate: initialDate ?? _selectedDay ?? DateTime.now(),
        onSubtaskGenerationRequested: (Task newTask) {
          // Close the current sheet
          Navigator.pop(context);
          // Show subtask generation sheet
          WidgetsBinding.instance.addPostFrameCallback((_) {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (context) => SubtaskGenerationSheet(
                mainTask: newTask,
                onSubtasksGenerated: (List<Task> subtasks) {
                  // Add subtasks to the list
                  setState(() {
                    _tasks.addAll(subtasks);
                    _tasks.sort((a, b) => a.taskDate.compareTo(b.taskDate));
                  });
                  _saveTasks();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added ${subtasks.length} subtasks'),
                    ),
                  );
                },
              ),
            );
          });
        },
      ),
    );
    if (result == true) {
      await _refreshTasks();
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
        // Calendar Format Selector
        Container(
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          color: Colors.grey[50],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Format selector dropdown
              DropdownButton<CalendarFormat>(
                value: _calendarFormat,
                onChanged: (CalendarFormat? newFormat) {
                  if (newFormat != null) {
                    setState(() {
                      _calendarFormat = newFormat;
                    });
                  }
                },
                items: _availableFormats.map((CalendarFormat format) {
                  return DropdownMenuItem<CalendarFormat>(
                    value: format,
                    child: Text(
                      _getFormatName(format),
                      style: TextStyle(fontSize: 14),
                    ),
                  );
                }).toList(),
                underline: Container(height: 0),
                icon: Icon(Icons.arrow_drop_down, color: Colors.blue[700]),
              ),

              // Quick format buttons
              Row(
                children: [
                  _buildFormatButton('Week', CalendarFormat.week),
                  SizedBox(width: 8),
                  _buildFormatButton('2 Weeks', CalendarFormat.twoWeeks),
                  SizedBox(width: 8),
                  _buildFormatButton('Month', CalendarFormat.month),
                ],
              ),
            ],
          ),
        ),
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
            availableCalendarFormats: const {
              CalendarFormat.month: 'Month',
              CalendarFormat.twoWeeks: '2 Weeks',
              CalendarFormat.week: 'Week',
            },
            selectedDayPredicate: (day) {
              return isSameDay(_selectedDay, day);
            },
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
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

  Widget _buildFormatButton(String label, CalendarFormat format) {
    return InkWell(
      onTap: () {
        setState(() {
          _calendarFormat = format;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _calendarFormat == format
              ? Colors.blue[700]
              : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: _calendarFormat == format ? Colors.white : Colors.grey[700],
            fontSize: 12,
            fontWeight: FontWeight.w500,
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
            Row(
              children: [
                if (task.isSubtask)
                  Icon(
                    Icons.subdirectory_arrow_right,
                    size: 16,
                    color: Colors.grey,
                  ),
                if (task.subtaskIds.isNotEmpty)
                  Icon(Icons.account_tree, size: 16, color: Colors.blue),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    task.name,
                    style: TextStyle(
                      fontSize: 16,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: task.isCompleted ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            if (showDate) ...[
              SizedBox(height: 4),
              Text(
                DateFormat('MMM dd, yyyy').format(task.taskDate),
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
            if (task.isSubtask && task.parentTaskId != null) ...[
              SizedBox(height: 2),
              FutureBuilder<Task?>(
                future: _getParentTask(task.parentTaskId!),
                builder: (context, snapshot) {
                  if (snapshot.hasData && snapshot.data != null) {
                    return Text(
                      'Part of: ${snapshot.data!.name}',
                      style: TextStyle(fontSize: 11, color: Colors.blue[600]),
                    );
                  }
                  return SizedBox();
                },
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
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // AI Subtask Generation Button - ADD THIS
            if (!task.isSubtask) // Don't show on subtasks
              IconButton(
                icon: Icon(Icons.auto_awesome, size: 20),
                color: Colors.purple,
                tooltip: 'Generate Subtasks with AI',
                onPressed: () => _generateSubtasksForTask(task),
              ),
            SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: () => _deleteTask(task.id),
            ),
          ],
        ),
      ),
    );
  }

  void _generateSubtasksForTask(Task task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SubtaskGenerationSheet(
        mainTask: task,
        onSubtasksGenerated: (List<Task> subtasks) {
          // Add all subtasks
          setState(() {
            _tasks.addAll(subtasks);
            _tasks.sort((a, b) => a.taskDate.compareTo(b.taskDate));
          });
          _saveTasks();

          // Show confirmation
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Added ${subtasks.length} subtasks for "${task.name}"',
              ),
              action: SnackBarAction(
                label: 'View',
                onPressed: () {
                  // Switch to calendar view and select the task date
                  setState(() {
                    _currentIndex = 0; // Switch to calendar tab
                    _selectedDay = task.taskDate;
                    _focusedDay = task.taskDate;
                  });
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<Task?> _getParentTask(String parentId) async {
    try {
      return _tasks.firstWhere((task) => task.id == parentId);
    } catch (e) {
      return null;
    }
  }
}

class AddTaskBottomSheet extends StatefulWidget {
  final Function(Task) onTaskAdded;
  final Function(Task)? onSubtaskGenerationRequested;
  final DateTime initialDate;

  const AddTaskBottomSheet({
    Key? key,
    required this.onTaskAdded,
    this.onSubtaskGenerationRequested,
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
    if (_taskNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please enter a task name')));
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please select a task date')));
      return;
    }

    final newTask = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _taskNameController.text.trim(),
      priority: _priority,
      hasReminder: _isReminderEnabled,
      reminderDate: _isReminderEnabled ? _selectedDate : null,
      reminderTime: _isReminderEnabled ? _selectedTime : null,
      createdAt: DateTime.now(),
      taskDate: _selectedDate!,
      isRepeating: _isRepeating,
      repeatType: _isRepeating ? _repeatType : 'none',
      notificationId: null, // Will be set if reminder is scheduled
    );

    bool notificationScheduled = false;

    if (_isReminderEnabled && _selectedTime != null) {
      try {
        final scheduledDateTime = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime!.hour,
          _selectedTime!.minute,
          0,
        );

        print('🔔 Attempting to schedule notification...');
        print('🔔 Task date: $_selectedDate');
        print('🔔 Task time: $_selectedTime');
        print('🔔 Combined scheduled time: $scheduledDateTime');
        print('🔔 Current time: ${DateTime.now()}');

        // Check if scheduled time is in the future
        if (scheduledDateTime.isBefore(DateTime.now())) {
          print('⚠️ Cannot schedule notification in the past');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Reminder time cannot be in the past'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          // Generate a unique notification ID
          final notificationId = DateTime.now().millisecondsSinceEpoch % 100000;
          newTask.notificationId = notificationId;

          // Schedule the notification
          await NotificationService.scheduleTaskReminder(
            id: notificationId,
            title: 'Task Reminder: ${_taskNameController.text}',
            body: 'Time to work on: ${_taskNameController.text}',
            scheduledDate: scheduledDateTime,
            payload: newTask.id,
          );

          print('✅ Notification scheduled with ID: $notificationId');
          print('✅ Scheduled for: $scheduledDateTime');
          notificationScheduled = true;
        }
      } catch (e) {
        print('🔴 Notification scheduling failed: $e');
      }
    }

    try {
      await NotificationService.showImmediateNotification(
        title: 'Task Added',
        body: '${_taskNameController.text} was added successfully!',
      );
    } catch (e) {
      print('🔴 Immediate notification failed: $e');
    }

    widget.onTaskAdded(newTask);

    final shouldGenerateSubtasks = await _askForSubtaskGeneration(newTask);

    if (shouldGenerateSubtasks) {
      Navigator.pop(context, true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showSubtaskGenerationSheet(newTask);
      });
    } else {
      Navigator.pop(context, true);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Task added successfully${notificationScheduled ? ' with reminder' : ''}!',
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<bool> _askForSubtaskGeneration(Task newTask) async {
    // Only ask for longer/complex tasks
    if (newTask.name.length < 10) return false;

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text('Generate Subtasks?'),
            content: Text(
              'Would you like to break "${newTask.name}" into smaller subtasks? '
              'This can help with planning and completion.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Not Now'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Generate Subtasks'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSubtaskGenerationSheet(Task mainTask) {}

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
              initialValue: _priority,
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
                initialValue: _repeatType,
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
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                ),
                child: Text('Add Task', style: TextStyle(fontSize: 16)),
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