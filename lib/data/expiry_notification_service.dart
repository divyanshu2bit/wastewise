import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'food_item.dart';

class ExpiryNotificationService {
  ExpiryNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _enabledKey = 'wastewise.expiry_reminders.enabled';
  final FlutterLocalNotificationsPlugin _plugin;
  SharedPreferences? _preferences;

  Future<void> initialize() async {
    _preferences ??= await SharedPreferences.getInstance();
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Etc/UTC'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open WasteWise'),
        windows: WindowsInitializationSettings(
          appName: 'WasteWise',
          appUserModelId: 'WasteWise.App',
          guid: '13f4a83b-2b04-45ce-a0ec-43e2cc69cc11',
        ),
        web: WebInitializationSettings(),
      ),
    );
  }

  Future<bool> get isEnabled async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!.getBool(_enabledKey) ?? false;
  }

  Future<bool> enable(List<FoodItem> items) async {
    final permission = await _requestPermission();
    if (!permission) return false;
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setBool(_enabledKey, true);
    await scheduleAll(items);
    return true;
  }

  Future<void> disable() async {
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setBool(_enabledKey, false);
    await _plugin.cancelAll();
  }

  Future<void> scheduleAll(List<FoodItem> items) async {
    if (!await isEnabled || !_supportsScheduling) return;
    await _plugin.cancelAll();
    for (final item in items.where((item) => !item.isConsumed)) {
      await scheduleForItem(item);
    }
  }

  Future<void> scheduleForItem(FoodItem item) async {
    if (!await isEnabled || !_supportsScheduling) return;
    final id = _notificationId(item.id);
    await _plugin.cancel(id: id);
    if (item.isConsumed) return;
    final reminder = reminderTime(item.expiryDate, DateTime.now());
    if (reminder == null) return;
    await _plugin.zonedSchedule(
      id: id,
      title: 'Use ${item.name} soon',
      body:
          'It is approaching its best-before date. Check your WasteWise pantry for ideas.',
      scheduledDate: tz.TZDateTime.from(reminder, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'wastewise_expiry',
          'Expiry reminders',
          channelDescription:
              'A gentle reminder before food reaches its best-before date.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        linux: LinuxNotificationDetails(),
        windows: WindowsNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: item.id,
    );
  }

  Future<void> cancelForItem(String itemId) =>
      _plugin.cancel(id: _notificationId(itemId));

  Future<void> showTestNotification() async {
    await _plugin.show(
      id: 0x5757,
      title: 'WasteWise reminders are ready',
      body: 'We will nudge you before food is due to expire.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'wastewise_expiry',
          'Expiry reminders',
          channelDescription:
              'A gentle reminder before food reaches its best-before date.',
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        linux: LinuxNotificationDetails(),
        windows: WindowsNotificationDetails(),
      ),
    );
  }

  Future<bool> _requestPermission() async {
    if (kIsWeb) {
      final web = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      if (web == null) return false;
      if (web.permissionStatus == WebNotificationPermission.granted) {
        return true;
      }
      await web.requestNotificationsPermission();
      return web.permissionStatus == WebNotificationPermission.granted;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macos != null) {
      return await macos.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  static DateTime? reminderTime(DateTime expiry, DateTime now) {
    final expiryMorning = DateTime(expiry.year, expiry.month, expiry.day, 9);
    final dayBefore = expiryMorning.subtract(const Duration(days: 1));
    if (dayBefore.isAfter(now)) return dayBefore;
    if (expiryMorning.isAfter(now)) return expiryMorning;
    return null;
  }

  bool get _supportsScheduling =>
      !kIsWeb && defaultTargetPlatform != TargetPlatform.linux;

  static int _notificationId(String itemId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in itemId.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
