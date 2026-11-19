import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

int notificationIdFor(String id) =>
    id.codeUnits.fold<int>(0, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);

String _notificationSound(String sound) => sound.startsWith('custom:')
    ? sound.substring('custom:'.length)
    : sound;

class ReminderNotifications {
  ReminderNotifications._();
  static final instance = ReminderNotifications._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _soundChannel = MethodChannel(
    'daily_tail/reminders',
  );
  bool _ready = false;

  Future<void> initialize() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Manila'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final a = await android?.requestNotificationsPermission();
    final i = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return (a ?? true) && (i ?? true);
  }

  Future<bool> notificationsEnabled() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<void> openSettings() async {
    if (kIsWeb) return;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.openAppNotificationSettings();
  }

  Future<bool> requestExactAlarmPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    if (await android.canScheduleExactNotifications() ?? false) return true;
    await android.requestExactAlarmsPermission();
    return await android.canScheduleExactNotifications() ?? false;
  }

  Future<String?> pickRingtone() async {
    if (kIsWeb) return null;
    try {
      return await _soundChannel.invokeMethod<String>('pickRingtone');
    } on PlatformException {
      return null;
    }
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String pet,
    required DateTime due,
    String mode = 'alarm',
    String sound = 'default',
    String intensity = 'normal',
  }) async {
    if (kIsWeb) return;
    await initialize();
    if (mode == 'alarm') {
      try {
        await _soundChannel.invokeMethod<void>('scheduleAlarm', {
          'id': id,
          'title': title,
          'pet': pet,
          'due': due.millisecondsSinceEpoch,
          'sound': sound,
          'intensity': intensity,
        });
        return;
      } on PlatformException {
        // Keep the standard reminder as a fallback on unsupported Androids.
      } on MissingPluginException {
        // Web and older installs continue to use the notification fallback.
      }
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final exactAllowed =
        await android?.canScheduleExactNotifications() ?? false;
    if (due.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: pet.isEmpty ? title : '$pet · $title',
      scheduledDate: tz.TZDateTime.from(due, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_tail_v2_${mode}_${sound == 'default'
              ? 'default'
              : sound == 'silent'
              ? 'silent'
              : 'custom_${notificationIdFor(sound)}'}_${intensity}',
          mode == 'alarm' ? 'Pet alarms' : 'Pet notifications',
          channelDescription: 'Scheduled pet care reminders',
          importance: intensity == 'quiet'
              ? Importance.low
              : (mode == 'alarm' || intensity == 'loud')
              ? Importance.max
              : Importance.defaultImportance,
          priority: intensity == 'quiet'
              ? Priority.low
              : (mode == 'alarm' || intensity == 'loud')
              ? Priority.max
              : Priority.defaultPriority,
          playSound: sound != 'silent',
          sound: sound == 'default' || sound == 'silent'
              ? null
              : UriAndroidNotificationSound(_notificationSound(sound)),
          audioAttributesUsage: mode == 'alarm'
              ? AudioAttributesUsage.alarm
              : AudioAttributesUsage.notification,
        ),
        iOS: DarwinNotificationDetails(presentSound: sound != 'silent'),
      ),
      androidScheduleMode: mode == 'alarm' && exactAllowed
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await initialize();
    try {
      await _soundChannel.invokeMethod<void>('cancelAlarm', {'id': id});
    } on PlatformException {
      // The notification below is still cancelled if native alarm support fails.
    } on MissingPluginException {
      // Older app installs may not yet have the native alarm bridge.
    }
    await _plugin.cancel(id: id);
  }
}
