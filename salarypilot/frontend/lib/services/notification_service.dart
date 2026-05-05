import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const int _dailyExpenseReminderId = 1001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(
          android: androidSettings, iOS: iosSettings),
    );

    // Request Android 13+ exact alarm permission
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  /// Schedule a daily 8 PM reminder that fires every day.
  /// Safe to call multiple times — cancels old one first.
  Future<void> scheduleDailyExpenseReminder() async {
    await initialize();
    await cancelDailyExpenseReminder(); // clear existing so we don't double-up

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      20, // 8 PM
      0,
    );
    // If it's already past 8 PM today, schedule for tomorrow
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'expense_reminder_channel',
      'Expense Reminders',
      channelDescription:
          'Daily reminders to log your expenses before midnight',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'Expense reminder',
      icon: '@mipmap/ic_launcher',
      color: Color.fromARGB(255, 0, 212, 106), // SPTheme.accent
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.zonedSchedule(
      _dailyExpenseReminderId,
      '💸 Don\'t forget your expenses!',
      'You haven\'t logged today\'s spending yet. Tap to log now and stay on track.',
      scheduled,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  /// Cancel the daily expense reminder (call when user has logged today).
  Future<void> cancelDailyExpenseReminder() async {
    await initialize();
    await _plugin.cancel(_dailyExpenseReminderId);
  }

  /// Check summary data and cancel if user has already logged today.
  Future<void> checkAndMaybeCancel(Map<String, dynamic> summary) async {
    final hasLogged = summary['has_logged_today'] as bool? ?? false;
    if (hasLogged) {
      await cancelDailyExpenseReminder();
    } else {
      // Re-ensure it's scheduled
      await scheduleDailyExpenseReminder();
    }
  }
}
