/// The reminder on Android and iOS with `flutter_local_notifications`
/// (BK-136). Local only: no server, no push, no exact alarm (the device may
/// show it some minutes later). See parent_reminder.dart for the rules.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'parent_reminder.dart';

/// The next [time] o'clock on this device after [now].
DateTime nextReminder(DateTime now, TimeOfDay time) {
  final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return today.isAfter(now)
      ? today
      : DateTime(now.year, now.month, now.day + 1, time.hour, time.minute);
}

/// The time zone that repeats the reminder: the center's (Egypt) when the
/// device's clock agrees with it, so that the hour stays the same in summer
/// time; else UTC, corrected at the next start of the app
/// **[Assumption – families in Egypt]**.
tz.Location reminderZone(DateTime local) {
  final cairo = tz.getLocation('Africa/Cairo');
  return tz.TZDateTime.from(local, cairo).timeZoneOffset == local.timeZoneOffset
      ? cairo
      : tz.UTC;
}

class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;

  static const int _id = 136;

  @override
  bool get available =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
        // Permission only when the parent turns the reminder on.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }();

  @override
  Future<bool> requestPermission() async {
    if (!available) return false;
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true) ??
        false;
  }

  @override
  Future<void> scheduleDaily(
    TimeOfDay time, {
    required String title,
    required String body,
  }) async {
    if (!available) return;
    await _init();
    final next = nextReminder(DateTime.now(), time);
    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: tz.TZDateTime.from(next, reminderZone(next)),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder',
          title,
          importance: Importance.low,
          priority: Priority.low,
          enableVibration: false,
          playSound: false,
        ),
        iOS: const DarwinNotificationDetails(
          presentBadge: false,
          presentSound: false,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    if (!available) return;
    await _init();
    await _plugin.cancel(id: _id);
  }
}
