import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'push_service.dart';

/// Local notifications: the iPhone's own banner on the Lock Screen and Home Screen, made on the phone. No APNs, no
/// server (the free Apple Personal Team can't do remote push; local notifications need nothing but the user's yes).
///
/// The permission is asked the first time one is actually needed ([ensurePermission]), never at launch.
abstract final class LocalNotify {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static Future<bool>? _ready;
  static int _nextId = 1;

  static const NotificationDetails _details = NotificationDetails(
    iOS: DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentList: true, presentSound: true),
    android: AndroidNotificationDetails(
      'plix_events',
      'Plix',
      channelDescription: 'When something you started in Plix finishes',
      importance: Importance.defaultImportance,
    ),
  );

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  /// Sets the plugin up. Asks nothing: all three iOS permission flags are off here. Safe to call more than once.
  static Future<bool> init() => _ready ??= _init();

  static Future<bool> _init() async {
    if (!_supported) return false;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      return true;
    } catch (e) {
      debugPrint('LocalNotify init: $e');
      return false;
    }
  }

  /// Asks for permission if it hasn't been answered yet (iOS shows its prompt only once; later calls just report the
  /// answer). True when Plix may show notifications.
  static Future<bool> ensurePermission() async {
    if (!await init()) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(alert: true, sound: true) ?? false;
        if (granted) unawaited(PushService.syncTokenIfAuthorized());
        return granted;
      }
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission() ?? false;
        if (granted) unawaited(PushService.syncTokenIfAuthorized());
        return granted;
      }
    } catch (e) {
      debugPrint('LocalNotify permission: $e');
    }
    return false;
  }

  /// Shows a notification now. Without permission the system drops it quietly.
  static Future<void> show(String title, String body) async {
    if (!await init()) return;
    try {
      await _plugin.show(id: _nextId++, title: title, body: body, notificationDetails: _details);
    } catch (e) {
      debugPrint('LocalNotify show: $e');
    }
  }

  /// Shows it only when Plix isn't on screen (backgrounded, or the phone locked). On screen, the in-app banner says it.
  static Future<void> showIfBackground(String title, String body) async {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) return;
    await show(title, body);
  }

  /// Schedules one [after] from now, so it can be seen from the Lock Screen or Home Screen (Settings → Testing).
  static Future<void> showIn(Duration after, String title, String body) async {
    if (!await init()) return;
    try {
      await _plugin.zonedSchedule(
        id: _nextId++,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.now(tz.UTC).add(after),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('LocalNotify schedule: $e');
    }
  }
}
