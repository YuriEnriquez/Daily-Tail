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
  void Function(String reminderId)? onReminderCompleted;

  Future<void> initialize() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Manila'));
    await _plugin.initialize(
      settings: InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          notificationCategories: [
            DarwinNotificationCategory(
              'barkify_reminder',
              actions: [
                DarwinNotificationAction.plain(
                  'mark_bark_reminder_completed',
                  'Mark completed',
                  options: {
                    DarwinNotificationActionOption.foreground,
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.actionId == 'mark_bark_reminder_completed') {
          final reminderId = response.payload;
          if (reminderId != null && reminderId.isNotEmpty) {
            onReminderCompleted?.call(reminderId);
          }
        }
      },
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

  Future<Map<String, dynamic>?> pickAudioFile() async {
    if (kIsWeb) return null;
    try {
      final res = await _soundChannel.invokeMapMethod<String, dynamic>('pickAudioFile');
      return res;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> hasRecordPermission() async {
    if (kIsWeb) return false;
    try {
      final res = await _soundChannel.invokeMethod<bool>('checkRecordPermission');
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestRecordPermission() async {
    if (kIsWeb) return false;
    try {
      final res = await _soundChannel.invokeMethod<bool>('requestRecordPermission');
      return res ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> startRecording() async {
    if (kIsWeb) return null;
    try {
      return await _soundChannel.invokeMethod<String>('startRecording');
    } on PlatformException {
      return null;
    }
  }

  Future<String?> stopRecording() async {
    if (kIsWeb) return null;
    try {
      return await _soundChannel.invokeMethod<String>('stopRecording');
    } on PlatformException {
      return null;
    }
  }

  Future<bool> previewSound({required String sound, required String intensity}) async {
    if (kIsWeb) return false;
    try {
      await _soundChannel.invokeMethod<void>('previewSound', {
        'sound': sound,
        'intensity': intensity,
      });
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stopSoundPreview() async {
    if (kIsWeb) return;
    try {
      await _soundChannel.invokeMethod<void>('stopPreviewSound');
    } on PlatformException {
      // Native preview is unavailable on this platform.
    } on MissingPluginException {
      // Native preview is unavailable on this platform.
    }
  }

  Future<void> schedule({
    required int id,
    required String title,
    required String pet,
    required DateTime due,
    String? reminderId,
    String mode = 'alarm',
    String sound = 'default',
    String intensity = 'normal',
    bool vibrate = true,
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
          'reminderId': reminderId ?? '',
          'sound': sound,
          'intensity': intensity,
          'vibrate': vibrate,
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
          enableVibration: vibrate,
          sound: sound == 'default' || sound == 'silent'
              ? null
              : UriAndroidNotificationSound(_notificationSound(sound)),
          audioAttributesUsage: mode == 'alarm'
              ? AudioAttributesUsage.alarm
              : AudioAttributesUsage.notification,
          actions: reminderId == null
              ? null
              : const [
                  AndroidNotificationAction(
                    'mark_bark_reminder_completed',
                    'Mark completed',
                    showsUserInterface: true,
                    cancelNotification: true,
                  ),
                ],
        ),
        iOS: DarwinNotificationDetails(
          presentSound: sound != 'silent',
          categoryIdentifier: reminderId == null ? null : 'barkify_reminder',
        ),
      ),
      androidScheduleMode: mode == 'alarm' && exactAllowed
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminderId,
    );
  }

  Future<void> showSellerMessage({
    required String shopId,
    required String shopName,
    required String message,
  }) async {
    if (kIsWeb || !await notificationsEnabled()) return;
    final id = notificationIdFor('seller-message-$shopId');
    await _plugin.show(
      id: id,
      title: shopName,
      body: message,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'seller_messages',
          'Seller messages',
          channelDescription: 'New replies from Goodies sellers',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'shop:$shopId',
    );
  }

  Future<void> clearSellerMessage(String shopId) async {
    if (kIsWeb) return;
    await initialize();
    await _plugin.cancel(id: notificationIdFor('seller-message-$shopId'));
  }

  Future<List<String>> takePendingAlarmCompletions() async {
    if (kIsWeb) return const [];
    try {
      final values = await _soundChannel.invokeListMethod<String>(
        'takePendingAlarmCompletions',
      );
      return values ?? const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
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
