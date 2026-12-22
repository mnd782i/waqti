import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/reminder_item.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String alarmChannelId = 'waqti_alarm_channel';
  static const String reminderChannelId = 'waqti_reminder_channel';
  static const String pomodoroChannelId = 'waqti_pomodoro_channel';

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    } catch (e) {
      debugPrint('Timezone init fallback to UTC: $e');
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);
    await _createChannels();
    _initialized = true;
  }

  Future<void> _createChannels() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        alarmChannelId,
        'Alarm Reminders | تنبيهات المنبه',
        description:
            'High-priority alarm notifications for scheduled reminders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        reminderChannelId,
        'Standard Reminders | التذكيرات العادية',
        description: 'Scheduled reminder notifications',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        pomodoroChannelId,
        'Pomodoro Timer | مؤقت بومودورو',
        description: 'Notifications when focus or break sessions finish',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  Future<bool> hasPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    final notificationsEnabled =
        await androidPlugin.areNotificationsEnabled() ?? true;
    final exactAlarmsAllowed =
        await androidPlugin.canScheduleExactNotifications() ?? true;
    return notificationsEnabled && exactAlarmsAllowed;
  }

  Future<bool> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;

    final notifGranted =
        await androidPlugin.requestNotificationsPermission() ?? true;
    final exactGranted =
        await androidPlugin.requestExactAlarmsPermission() ?? true;
    return notifGranted && exactGranted;
  }

  NotificationDetails _buildReminderDetails(ReminderItem reminder) {
    final vibrationPattern = Int64List.fromList([0, 600, 300, 600, 300, 800]);
    final bodyText = reminder.note.trim().isNotEmpty
        ? '${reminder.title}\n${reminder.note}'
        : reminder.title;

    final androidDetails = reminder.soundAsAlarm
        ? AndroidNotificationDetails(
            alarmChannelId,
            'Alarm Reminders | تنبيهات المنبه',
            channelDescription:
                'High-priority alarm notifications for scheduled reminders',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            fullScreenIntent: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            vibrationPattern: vibrationPattern,
            visibility: NotificationVisibility.public,
            styleInformation: BigTextStyleInformation(bodyText),
          )
        : AndroidNotificationDetails(
            reminderChannelId,
            'Standard Reminders | التذكيرات العادية',
            channelDescription: 'Scheduled reminder notifications',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
            visibility: NotificationVisibility.public,
            styleInformation: BigTextStyleInformation(bodyText),
          );

    return NotificationDetails(android: androidDetails);
  }

  Future<void> scheduleReminder(
    ReminderItem reminder, {
    required String headerLabel,
  }) async {
    if (!_initialized) await init();
    if (!reminder.isEnabled) {
      await cancelReminder(reminder.notificationId);
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime.from(reminder.scheduledAt, tz.local);

    if (reminder.repeatMode == ReminderRepeat.daily) {
      while (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
    } else if (reminder.repeatMode == ReminderRepeat.weekly) {
      while (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 7));
      }
    } else if (scheduled.isBefore(now)) {
      // One-time reminder in the past cannot be scheduled in the future.
      return;
    }

    final DateTimeComponents? matchComponent = switch (reminder.repeatMode) {
      ReminderRepeat.none => null,
      ReminderRepeat.daily => DateTimeComponents.time,
      ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
    };

    final bodyText = reminder.note.trim().isNotEmpty
        ? '${reminder.title} — ${reminder.note}'
        : reminder.title;

    await _plugin.zonedSchedule(
      id: reminder.notificationId,
      title: '⏰ $headerLabel',
      body: bodyText,
      scheduledDate: scheduled,
      notificationDetails: _buildReminderDetails(reminder),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: matchComponent,
      payload: reminder.id,
    );
  }

  Future<void> cancelReminder(int notificationId) async {
    if (!_initialized) await init();
    await _plugin.cancel(id: notificationId);
  }

  Future<void> showTestAlarm({
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();
    final vibrationPattern = Int64List.fromList([0, 500, 250, 500]);
    await _plugin.show(
      id: 999999,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          alarmChannelId,
          'Alarm Reminders | تنبيهات المنبه',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          vibrationPattern: vibrationPattern,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }

  Future<void> showPomodoroNotification({
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();
    await _plugin.show(
      id: 888888,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          pomodoroChannelId,
          'Pomodoro Timer | مؤقت بومودورو',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }
}
