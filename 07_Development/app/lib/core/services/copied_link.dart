import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// S30 smart paste (Mikky, 2026-12-01): is there probably a web link on the clipboard, asked without reading it.
///
/// iOS answers through `plix/clipboard` (ios/Runner/AppDelegate.swift): `UIPasteboard.detectPatterns` for a probable
/// web URL, which shows no "pasted from" banner, plus the pasteboard's `changeCount`. The clipboard itself is only read
/// (Clipboard.getData) when the person taps the card. Android and everything else: no detection, never a card.
abstract final class CopiedLink {
  static const MethodChannel _channel = MethodChannel('plix/clipboard');
  static const String _key = 'copied_link_done_change_count';

  /// The pasteboard's change count when a web link is probably on it and the person hasn't dismissed or used that
  /// copy yet; null otherwise.
  static Future<int?> pending() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
    try {
      final r = await _channel.invokeMapMethod<String, Object?>('hasProbableUrl');
      if (r == null || r['url'] != true) return null;
      final count = (r['changeCount'] as num?)?.toInt();
      if (count == null) return null;
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_key) == count ? null : count;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// This copy has been dismissed or used: don't offer it again until something new is copied.
  static Future<void> done(int changeCount) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, changeCount);
  }
}
