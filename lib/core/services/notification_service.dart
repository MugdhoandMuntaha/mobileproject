import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../../features/routine/domain/entities/class_session.dart';
import '../../features/tasks/domain/entities/student_task.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // 1. Initialize Timezones
    tz.initializeTimeZones();
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

    // 2. Android settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 3. iOS/Darwin settings
    const DarwinInitializationSettings darwinSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // 4. Combine settings
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    // 5. Initialize plugin
    await _plugin.initialize(settings: initSettings);

    // Create Notification Channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'unihub_reminders',
      'UniHub Reminders',
      description: 'Notifications for class schedules and tasks deadlines.',
      importance: Importance.max,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // Task Reminders (24 hours and 1 hour before)
  Future<void> scheduleTaskReminders(StudentTask task) async {
    final int baseId = task.id.hashCode;

    // Cancel existing reminders first
    await cancelTaskReminders(task.id);

    if (task.isCompleted) return;

    final now = DateTime.now();

    // 24 Hour Reminder
    final reminder24h = task.deadline.subtract(const Duration(hours: 24));
    if (reminder24h.isAfter(now)) {
      await _scheduleNotification(
        id: baseId,
        title: 'Task Deadline in 24 Hours',
        body: 'Your task "${task.title}" is due tomorrow.',
        scheduledDate: reminder24h,
        payload: 'task_${task.id}',
      );
    }

    // 1 Hour Reminder
    final reminder1h = task.deadline.subtract(const Duration(hours: 1));
    if (reminder1h.isAfter(now)) {
      await _scheduleNotification(
        id: baseId + 1,
        title: 'Task Deadline in 1 Hour',
        body: 'Your task "${task.title}" is due in 1 hour.',
        scheduledDate: reminder1h,
        payload: 'task_${task.id}',
      );
    }
  }

  Future<void> cancelTaskReminders(String taskId) async {
    final int baseId = taskId.hashCode;
    await _plugin.cancel(id: baseId);
    await _plugin.cancel(id: baseId + 1);
  }

  // Class reminders (15 minutes before start, recurring weekly)
  Future<void> scheduleClassReminder(ClassSession session) async {
    final int notificationId = session.id.hashCode;

    // Cancel existing class reminder
    await cancelClassReminder(session.id);

    final parts = session.startTime.split(':');
    final int hour = int.parse(parts[0]);
    final int minute = int.parse(parts[1]);

    // Calculate next class occurrence and subtract 15 minutes
    final nextClass = _nextInstanceOfWeekdayAndTime(session.dayOfWeek, hour, minute);
    final reminderTime = nextClass.subtract(const Duration(minutes: 15));

    await _plugin.zonedSchedule(
      id: notificationId,
      title: 'Class Starting Soon',
      body: '"${session.subjectName}" starts in 15 mins at Room ${session.roomNo} (${session.buildingName}).',
      scheduledDate: reminderTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'unihub_reminders',
          'UniHub Reminders',
          channelDescription: 'Notifications for class schedules and tasks deadlines.',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> cancelClassReminder(String sessionId) async {
    await _plugin.cancel(id: sessionId.hashCode);
  }

  // Helper: Schedule a single timezone-aware notification
  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required String payload,
  }) async {
    final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tzDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'unihub_reminders',
          'UniHub Reminders',
          channelDescription: 'Notifications for class schedules and tasks deadlines.',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          badgeNumber: 1,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );
  }

  // Helper: Calculate next weekly occurrence of a day and time
  tz.TZDateTime _nextInstanceOfWeekdayAndTime(int dayOfWeek, int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    
    // dayOfWeek mapping: 1 (Mon) - 7 (Sun)
    // tz.TZDateTime weekday matches 1 (Mon) - 7 (Sun)
    tz.TZDateTime scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    while (scheduledDate.weekday != dayOfWeek) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 7));
    }

    return scheduledDate;
  }
}
