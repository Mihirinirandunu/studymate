import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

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

    await notifications.initialize(settings);
  }

  static Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      print('🔔 Starting notification scheduling...');

      // Convert to timezone datetime
      final tz.TZDateTime scheduledTime = tz.TZDateTime.from(
        scheduledDate,
        tz.local,
      );
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

      print('🔔 Scheduled for: $scheduledTime');
      print('🔔 Current time: $now');

      // Check if it's in the future
      if (scheduledTime.isBefore(now)) {
        print('❌ Time is in the past, showing immediate notification');
        await _showImmediateNotification(id, title, body);
        return;
      }

      // Schedule the notification
      await notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_reminder_channel',
            'Task Reminders',
            channelDescription: 'Reminders for your study tasks',
            importance: Importance.max,
            priority: Priority.high,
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
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );

      print('✅ Notification scheduled successfully!');
    } catch (e) {
      print('💥 Error scheduling notification: $e');
      // Fallback to immediate notification
      await _showImmediateNotification(id, 'Task: $title', body);
    }
  }

  static Future<void> _showImmediateNotification(
    int id,
    String title,
    String body,
  ) async {
    await notifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminder_channel',
          'Task Reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> showTestNotification() async {
    await _showImmediateNotification(
      999,
      'Test Notification',
      'This is a test notification!',
    );
  }

  static Future<void> cancelReminder(int id) async {
    await notifications.cancel(id);
  }
}
