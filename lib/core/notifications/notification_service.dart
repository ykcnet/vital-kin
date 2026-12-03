import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/reminder.dart';
import '../../domain/rules/quiet_hours.dart';
import '../../domain/rules/reminder_schedule.dart';

/// 通知排程介面；測試以假實作取代，避免碰平台通道。
abstract interface class ReminderScheduler {
  Future<bool> requestPermission();

  /// [skipToday] 為 true 時，今天的提醒不排（當天已有血壓紀錄）。
  /// [quietStart]/[quietEnd] 為 `HH:mm`；落在安靜時段的提醒不排程。
  Future<void> sync(
    List<Reminder> reminders, {
    bool skipToday = false,
    String? quietStart,
    String? quietEnd,
  });

  /// 清除所有已排程提醒（刪除全部資料時使用）。
  Future<void> cancelAll();
}

/// 本機每日提醒（P1-10）。P1 先支援 Android；其他平台回報允許但不排程。
class NotificationService implements ReminderScheduler {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// 由通知啟動 App 時要前往的路由。
  String? initialRoute;

  /// 通知被點擊時呼叫（由 App 設定 router）。
  void Function(String route)? onTap;

  static const int _morningId = 1001;
  static const int _eveningId = 1002;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // 取不到時區時沿用預設，不阻擋 App 啟動。
    }

    const android = AndroidInitializationSettings('ic_notification');
    const windows = WindowsInitializationSettings(
      appName: 'VitalKin',
      appUserModelId: 'com.vitalkin.app',
      guid: 'c9c4e3e2-1f4a-4b7a-9d2e-6b0f0c1a2d3e',
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, windows: windows),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) onTap?.call(route);
      },
    );

    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        initialRoute = launch?.notificationResponse?.payload;
      }
    } catch (_) {
      // 部分平台不支援查詢啟動來源，忽略。
    }
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<void> sync(
    List<Reminder> reminders, {
    bool skipToday = false,
    String? quietStart,
    String? quietEnd,
  }) async {
    await init();
    // P1 僅 Android 提供每日排程；桌機版先不排程。
    if (defaultTargetPlatform != TargetPlatform.android) return;
    for (final reminder in reminders) {
      final id = reminder.type == ReminderType.bpMorning
          ? _morningId
          : _eveningId;
      final quiet = isWithinQuietHours(
        reminder.hour,
        reminder.minute,
        start: quietStart,
        end: quietEnd,
      );
      if (reminder.enabled && !quiet) {
        await _scheduleDaily(id, reminder, skipToday: skipToday);
      } else {
        await _plugin.cancel(id: id);
      }
    }
  }

  @override
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAllPendingNotifications();
  }

  Future<void> _scheduleDaily(
    int id,
    Reminder reminder, {
    required bool skipToday,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    final localNext = nextReminderAt(
      now: DateTime(now.year, now.month, now.day, now.hour, now.minute),
      hour: reminder.hour,
      minute: reminder.minute,
      skipToday: skipToday,
    );
    final next = tz.TZDateTime(
      tz.local,
      localNext.year,
      localNext.month,
      localNext.day,
      reminder.hour,
      reminder.minute,
    );

    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: next,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'bp_reminder',
          '血壓提醒',
          channelDescription: '每天提醒量血壓',
          icon: 'ic_notification',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: '量血壓時間',
      body: '${reminder.type.label}時間到了，記得記錄今天的血壓。',
      payload: '/bp/new',
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
