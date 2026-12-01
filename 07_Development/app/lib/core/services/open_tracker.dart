import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/supabase_config.dart';
import 'activity_log.dart';

/// Counts a real open of a shared resource (S32 Download, S33 Viewer) towards its publisher's "students helped" and
/// point (FR-LDB-02, FR-LDB-04, AC-LDB-02), through the `record_open` Edge Function in count-only mode (`sign: false`).
///
/// The file itself still comes from `get_resource_url`; this never blocks or slows the open. Previews (S32 pages) never
/// call it. Once per person per resource from this phone is enough: the server de-duplicates per member or install and
/// ignores the publisher's own opens, so the local memo only saves calls. A failed call (offline, function not
/// deployed) isn't remembered, so the next open tries again.
abstract final class OpenTracker {
  static const _installKey = 'install_id';
  static const _reportedKey = 'opens_reported';
  static final Set<String> _inFlight = {};

  static final RegExp _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  /// Fire and forget. With [title], the open also goes in the student's own Activity (on this phone only).
  static void recordOpen(String resourceId, {String? title, bool video = false}) {
    if (title != null && title.isNotEmpty) {
      ActivityLog.add(ActivityKind.opened, '${video ? 'Watched' : 'Opened'} $title',
          target: resourceId, route: '/explore/r/$resourceId', dedupeWithin: const Duration(hours: 6));
    }
    unawaited(_record(resourceId));
  }

  static Future<void> _record(String resourceId) async {
    if (!_uuid.hasMatch(resourceId)) return; // mock or local items
    String who = 'guest';
    try {
      who = SupabaseConfig.client.auth.currentUser?.id ?? 'guest';
    } catch (_) {}
    final memo = '$who:$resourceId';
    if (!_inFlight.add(memo)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final reported = prefs.getStringList(_reportedKey) ?? const <String>[];
      if (reported.contains(memo)) return;

      final res = await SupabaseConfig.client.functions.invoke('record_open', body: {
        'resource_id': resourceId,
        'install_id': await _installId(prefs),
        'sign': false,
      });
      final data = res.data;
      if (data is Map && data['ok'] == true) {
        final next = [...reported, memo];
        // Keep the memo small; the server de-duplicates anyway.
        await prefs.setStringList(_reportedKey, next.length > 500 ? next.sublist(next.length - 500) : next);
      }
    } catch (e) {
      debugPrint('record_open not counted (will retry on the next open): $e');
    } finally {
      _inFlight.remove(memo);
    }
  }

  /// The anonymous install ID (PRD §6 Privacy): a random UUID v4 made once per install, never tied to a name.
  static Future<String> _installId(SharedPreferences prefs) async {
    final existing = prefs.getString(_installKey);
    if (existing != null && _uuid.hasMatch(existing)) return existing;
    final rnd = Random.secure();
    final b = List<int>.generate(16, (_) => rnd.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    final id = '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
    await prefs.setString(_installKey, id);
    return id;
  }
}
