import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/prayer_model.dart';
import '../utils/router.dart';

// ─── Notification Service ─────────────────────────────────────────────────────
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static final _messaging = FirebaseMessaging.instance;

  static Future<void> init() async {
    // Init timezone data
    tz.initializeTimeZones();

    // Request FCM permissions
    await _messaging.requestPermission(
      alert: true, badge: true, sound: true,
    );

    // Local notifications init
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Handle foreground FCM messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
  }

  static void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    routerKey.currentContext?.go('/prayer/$payload');
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;
    _showLocalNotification(
      title: notification.title ?? 'Praylog',
      body: notification.body ?? '',
      payload: message.data['prayerId'],
    );
  }

  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'praylog_channel',
      'Praylog',
      channelDescription: 'Prayer reminders and answered prayer alerts',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFFC9A84C),
    );
    const iosDetails = DarwinNotificationDetails();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: payload,
    );
  }

  /// Schedule a daily prayer reminder at [time] for the given prayer.
  static const int _dailyReminderId = 0;

  static Future<void> schedulePrayerReminder(Prayer prayer, DateTime time) async {
    await _plugin.zonedSchedule(
      prayer.id.hashCode,
      '🙏 Time to pray',
      prayer.title,
      _nextInstanceOf(time),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'praylog_reminders',
          'Prayer Reminders',
          channelDescription: 'Scheduled daily prayer reminders',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFFC9A84C),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: prayer.id,
    );
  }

  static Future<void> scheduleDailyReminder({
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = DateTime.now();
    final scheduleTime = DateTime(now.year, now.month, now.day, hour, minute);
    await _plugin.zonedSchedule(
      _dailyReminderId,
      title,
      body,
      _nextInstanceOf(scheduleTime),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'praylog_daily_reminder',
          'Daily Prayer Reminder',
          channelDescription: 'Daily reminder to check your prayer list',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFFC9A84C),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: null,
    );
  }

  static Future<void> cancelDailyReminder() async {
    await _plugin.cancel(_dailyReminderId);
  }

  static tz.TZDateTime _nextInstanceOf(DateTime time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<String?> getFcmToken() => _messaging.getToken();
}
