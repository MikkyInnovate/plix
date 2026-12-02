import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../router/routes.dart';
import '../config/supabase_config.dart';
import 'local_notify.dart';

/// Top-level background handler required by firebase_messaging.
/// System notifications sent with a `notification` payload are displayed by
/// APNs/FCM automatically when backgrounded; this keeps background isolates valid.
@pragma('vm:entry-point')
Future<void> plixFirebaseBackgroundHandler(RemoteMessage message) async {
  // Data-only wakes can be handled here later if needed.
}

/// Live push notifications (FCM + APNs) backed by Supabase `devices`,
/// `notification_settings`, and `push_outbox` (FR-NOT-01..04).
///
/// Safe in tests, web, and simulators: every Firebase / Supabase call checks
/// readiness and catches platform/network errors so nothing ever crashes or
/// blocks cold start.
abstract final class PushService {
  static bool _initialized = false;
  static StreamSubscription<String>? _tokenSub;
  static StreamSubscription<RemoteMessage>? _foregroundSub;
  static StreamSubscription<RemoteMessage>? _openedSub;

  static void Function(String route)? _navigate;
  static String? _pendingRoute;

  static const Set<String> settingColumns = {
    'send_received',
    'send_request',
    'status_change',
    'helped',
    'top10',
    'icon_earned',
  };

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  static bool get _firebaseReady => _supported && Firebase.apps.isNotEmpty;

  static String get _platformName => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  /// Wires FCM listeners without prompting for permission (FR-NOT-01).
  static Future<void> init() async {
    if (_initialized || !_firebaseReady) return;
    _initialized = true;

    try {
      FirebaseMessaging.onBackgroundMessage(plixFirebaseBackgroundHandler);

      final messaging = FirebaseMessaging.instance;

      // On iOS 14+, let the system display foreground notification banners natively
      // so we don't duplicate banners with LocalNotify.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      // On Android, FCM does not show system banners while the app is foregrounded,
      // so forward notification payloads to LocalNotify.
      _foregroundSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (defaultTargetPlatform != TargetPlatform.android) return;
        final notif = message.notification;
        final title = notif?.title ?? (message.data['title'] as String?);
        final body = notif?.body ?? (message.data['body'] as String?);
        if (title != null && title.isNotEmpty) {
          unawaited(LocalNotify.show(title, body ?? ''));
        }
      });

      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

      _tokenSub = messaging.onTokenRefresh.listen((String newToken) {
        unawaited(_upsertToken(newToken));
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _handleTap(initial);
      }

      // If the user is already signed in and previously granted notification
      // permission, silently keep their device token fresh.
      unawaited(syncTokenIfAuthorized());
    } catch (e) {
      debugPrint('PushService.init notice: $e');
    }
  }

  /// Connects the app router so tapping a remote notification navigates cleanly.
  static void attachRouter(void Function(String route) navigate) {
    _navigate = navigate;
    final pending = _pendingRoute;
    if (pending != null) {
      _pendingRoute = null;
      navigate(pending);
    }
  }

  static void detachRouter() {
    _navigate = null;
  }

  /// Pure route mapper for notification tap payloads (FR-NOT-02).
  @visibleForTesting
  static String? routeForPushData(Map<String, dynamic> data) {
    final explicit = data['route'];
    if (explicit is String && explicit.startsWith('/')) return explicit;

    final kind = data['kind']?.toString();
    switch (kind) {
      case 'send_received':
        return R.s16;
      case 'send_request':
        return R.s17;
      case 'status_change':
      case 'helped':
        return R.s60;
      case 'top10':
        return R.s50;
      case 'icon_earned':
        return R.s62;
      default:
        return null;
    }
  }

  static void _handleTap(RemoteMessage message) {
    final route = routeForPushData(message.data);
    if (route == null) return;
    final nav = _navigate;
    if (nav != null) {
      nav(route);
    } else {
      _pendingRoute = route;
    }
  }

  /// Requests OS notification permission (shown once after Tag creation or when
  /// enabling notifications in Settings), then registers the FCM token and
  /// initializes `notification_settings` on Supabase.
  static Future<bool> requestAndRegister() async {
    if (!_firebaseReady) return false;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!granted) return false;
      await _ensureDefaultSettingsRow();
      await _registerCurrentToken();
      return true;
    } catch (e) {
      debugPrint('PushService.requestAndRegister notice: $e');
      return false;
    }
  }

  /// Checks permission WITHOUT showing a prompt. If already granted and the user
  /// is signed in, registers the current FCM token and ensures a settings row exists.
  static Future<void> syncTokenIfAuthorized() async {
    if (!_firebaseReady) return;
    final uid = _currentUserId();
    if (uid == null) return;
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (!granted) return;
      await _registerCurrentToken();
      await _ensureDefaultSettingsRow();
    } catch (e) {
      debugPrint('PushService.syncTokenIfAuthorized notice: $e');
    }
  }

  /// Removes this device's FCM token from Supabase `public.devices` before sign-out
  /// so signed-out phones stop receiving pushes for the previous account.
  static Future<void> unregisterDevice() async {
    if (!_firebaseReady) return;
    final uid = _currentUserId();
    if (uid == null) return;
    try {
      final token = await _safeGetToken();
      if (token == null || token.isEmpty) return;
      await SupabaseConfig.client
          .from('devices')
          .delete()
          .eq('profile_id', uid)
          .eq('fcm_token', token);
    } catch (e) {
      debugPrint('PushService.unregisterDevice notice: $e');
    }
  }

  /// Loads the member's notification preferences from `public.notification_settings`.
  /// Returns null if guest, offline, or the table is unavailable.
  static Future<Map<String, bool>?> loadSettings() async {
    final uid = _currentUserId();
    if (uid == null) return null;
    try {
      final row = await SupabaseConfig.client
          .from('notification_settings')
          .select('send_received, send_request, status_change, helped, top10, icon_earned')
          .eq('profile_id', uid)
          .maybeSingle();
      if (row == null) return null;
      return {
        for (final col in settingColumns)
          if (row[col] is bool) col: row[col] as bool,
      };
    } catch (e) {
      debugPrint('PushService.loadSettings notice: $e');
      return null;
    }
  }

  /// Persists a single notification preference switch to `public.notification_settings`.
  static Future<void> updateSetting(String column, bool value) async {
    if (!settingColumns.contains(column)) return;
    final uid = _currentUserId();
    if (uid == null) return;
    try {
      await SupabaseConfig.client.from('notification_settings').upsert(
        {'profile_id': uid, column: value},
        onConflict: 'profile_id',
      );
      if (value) {
        unawaited(syncTokenIfAuthorized());
      }
    } catch (e) {
      debugPrint('PushService.updateSetting notice: $e');
    }
  }

  static String? _currentUserId() {
    try {
      return SupabaseConfig.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _safeGetToken() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // On real iPhones, APNs token delivery can lag slightly after permission grant.
        // On iOS Simulator, APNs token stays null; bail cleanly without throwing.
        String? apns = await FirebaseMessaging.instance.getAPNSToken();
        for (var i = 0; i < 10 && apns == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          apns = await FirebaseMessaging.instance.getAPNSToken();
        }
        if (apns == null) return null;
      }
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('PushService.getToken notice: $e');
      return null;
    }
  }

  static Future<void> _registerCurrentToken() async {
    final token = await _safeGetToken();
    if (token == null || token.isEmpty) return;
    await _upsertToken(token);
  }

  static Future<void> _upsertToken(String token) async {
    final uid = _currentUserId();
    if (uid == null) return;
    try {
      await SupabaseConfig.client.from('devices').upsert(
        {
          'profile_id': uid,
          'fcm_token': token,
          'platform': _platformName,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'fcm_token',
      );
    } catch (e) {
      debugPrint('PushService.upsertToken notice: $e');
    }
  }

  static Future<void> _ensureDefaultSettingsRow() async {
    final uid = _currentUserId();
    if (uid == null) return;
    try {
      await SupabaseConfig.client.from('notification_settings').upsert(
        {'profile_id': uid},
        onConflict: 'profile_id',
        ignoreDuplicates: true,
      );
    } catch (e) {
      debugPrint('PushService.ensureDefaultSettingsRow notice: $e');
    }
  }

  /// For test cleanup only.
  @visibleForTesting
  static Future<void> disposeForTest() async {
    await _tokenSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
    _tokenSub = null;
    _foregroundSub = null;
    _openedSub = null;
    _navigate = null;
    _pendingRoute = null;
    _initialized = false;
  }
}
