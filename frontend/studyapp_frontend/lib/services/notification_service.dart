import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  static late tz.Location _localLocation;
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    print('🔔 Initializing notification service...');

    try {
      // Initialize timezone
      tz.initializeTimeZones();
      print('✅ Timezone initialized');

      _localLocation = tz.local;
      print('✅ Timezone initialized: ${_localLocation.name}');

      // Request permission for Android 13+
      await _requestPermissions();

      // Create notification channels for Android
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await notifications.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          print('🔔 Notification tapped: ${response.payload}');
        },
      );

      // Create notification channel for Android
      await _createNotificationChannel();

      print('✅ Notification service initialized successfully');
      _isInitialized = true;
    } catch (e) {
      print('❌ Error initializing notification service: $e');
    }
  }

  // Get the user's local timezone
  static tz.Location getLocalTimeZone() {
    if (!_isInitialized) {
      tz.initializeTimeZones();
      _localLocation = tz.local;
    }
    return _localLocation;
  }

  static Future<void> _requestPermissions() async {
    try {
      // For Android 13+
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        print('📱 Requesting notification permission...');
        await Permission.notification.request();
      }
    } catch (e) {
      print('⚠️ Could not request permissions: $e');
    }
  }

  static Future<void> _createNotificationChannel() async {
    try {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'task_reminder_channel', // channel id
        'Task Reminders', // channel name
        description: 'Reminders for your study tasks',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      await notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      print('✅ Notification channel created');
    } catch (e) {
      print('❌ Error creating notification channel: $e');
    }
  }

  // This is the method your TaskScreen is calling
  static Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    try {
      print('🔔 Starting notification scheduling...');
      print('🔔 Task: $title');
      print('🔔 Body: $body');
      print('🔔 Scheduled for: $scheduledDate');
      print('🔔 Notification ID: $id');

      tz.initializeTimeZones();

      // Force Sri Lanka timezone (Asia/Colombo)
      final location = tz.getLocation('Asia/Colombo');
      print('🔔 Forcing timezone: ${location.name}');

      // Debug current time in various timezones
      print('🔔 Current UTC time: ${DateTime.now().toUtc()}');
      print('🔔 Current local time: ${DateTime.now()}');
      print('🔔 Current Asia/Colombo: ${tz.TZDateTime.now(location)}');

      // Convert scheduledDate to Asia/Colombo timezone
      final scheduledLocal = scheduledDate.toLocal();
      print('🔔 Scheduled time (local): $scheduledLocal');

      // Create TZDateTime in Asia/Colombo timezone
      final scheduledTime = tz.TZDateTime.from(scheduledLocal, location);
      final now = tz.TZDateTime.now(location);

      print('🔔 Scheduled time (Asia/Colombo): $scheduledTime');
      print('🔔 Current time (Asia/Colombo): $now');
      print('🔔 Time difference: ${scheduledTime.difference(now)}');
      print('🔔 Is in future? ${scheduledTime.isAfter(now)}');

      // Check if it's in the future
      if (scheduledTime.isBefore(now)) {
        print('⚠️ Time is in the past, scheduling for 1 minute from now');
        final newTime = now.add(const Duration(minutes: 1));
        await _scheduleNotification(
          id: id,
          title: title,
          body: body,
          scheduledTime: newTime,
          payload: payload,
        );
        return;
      }

      // Schedule the notification
      await _scheduleNotification(
        id: id,
        title: title,
        body: body,
        scheduledTime: scheduledTime,
        payload: payload,
      );

      print('✅ Notification scheduled successfully!');
      print('✅ Will trigger at: $scheduledTime');
    } catch (e) {
      print('💥 Error scheduling notification: $e');
      print('💥 Stack trace: ${e.toString()}');

      // Try to show an error notification
      try {
        await showImmediateNotification(
          title: 'Reminder Error',
          body: 'Could not set reminder for $title',
        );
      } catch (_) {}
    }
  }

  static Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledTime,
    String? payload,
  }) async {
    print('🔔 Scheduling notification for: $scheduledTime');
    print('🔔 Current device time: ${DateTime.now()}');

    await notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminder_channel',
          'Task Reminders',
          channelDescription: 'Reminders for your study tasks',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('notification'),
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 500, 250, 500]),
          autoCancel: true,
          showWhen: true,
          when: scheduledTime.millisecondsSinceEpoch,
          timeoutAfter: 60000,
          styleInformation: BigTextStyleInformation(body),
          colorized: true,
          color: const Color.fromARGB(255, 0, 122, 255),
        ),
        iOS: DarwinNotificationDetails(
          sound: 'default',
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          badgeNumber: 1,
        ),
      ),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      androidAllowWhileIdle: true,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );

    print('🔔 Notification scheduled with ID: $id');
  }

  // This is showImmediateNotification (renamed for consistency)
  static Future<void> showImmediateNotification({
    required String title,
    required String body,
  }) async {
    print('🔔 Showing immediate notification: $title');

    try {
      await notifications.show(
        DateTime.now().millisecondsSinceEpoch % 100000,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_reminder_channel',
            'Task Reminders',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
      print('✅ Immediate notification shown');
    } catch (e) {
      print('❌ Error showing immediate notification: $e');
    }
  }

  // This is showTestNotification
  static Future<void> showTestNotification() async {
    print('🔔 Showing test notification...');

    await showImmediateNotification(
      title: 'Test Notification',
      body: 'This is a test notification from Study App!',
    );
  }

  // This is cancelReminder
  static Future<void> cancelReminder(int id) async {
    print('🗑️ Cancelling notification with ID: $id');
    await notifications.cancel(id);
  }

  static Future<void> cancelAllReminders() async {
    print('🗑️ Cancelling all notifications');
    await notifications.cancelAll();
  }

  // Debug method to log pending notifications
  static Future<void> _logPendingNotifications() async {
    try {
      final pendingNotifications = await notifications
          .pendingNotificationRequests();
      print('📋 Pending notifications: ${pendingNotifications.length}');

      for (var notification in pendingNotifications) {
        print('   - ID: ${notification.id}, Title: ${notification.title}');
      }
    } catch (e) {
      print('❌ Error logging pending notifications: $e');
    }
  }

  static void debugTimezoneInfo() {
    print('🌍 TIMEZONE DEBUG INFO:');
    print('🌍 Device local time: ${DateTime.now()}');
    print('🌍 Device UTC time: ${DateTime.now().toUtc()}');
    print('🌍 Device timezone name: ${DateTime.now().timeZoneName}');
    print('🌍 Device timezone offset: ${DateTime.now().timeZoneOffset}');

    try {
      tz.initializeTimeZones();
      final timezones = ['UTC', 'Asia/Colombo', 'Asia/Kolkata', tz.local.name];

      for (var tzName in timezones) {
        try {
          final location = tz.getLocation(tzName);
          final now = tz.TZDateTime.now(location);
          print('🌍 $tzName: $now');
        } catch (e) {
          print('🌍 Error getting $tzName: $e');
        }
      }
      print('🌍 Available locations:');
      print('🌍 - UTC: ${tz.getLocation('UTC').name}');
      print('🌍 - Asia/Colombo: ${tz.getLocation('Asia/Colombo').name}');
      print('🌍 - Local: ${tz.local.name}');
    } catch (e) {
      print('🌍 TZ Error: $e');
    }
    print('🌍 END TIMEZONE DEBUG ======================\n');
  }
}
