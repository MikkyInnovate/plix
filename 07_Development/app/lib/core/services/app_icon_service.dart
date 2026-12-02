import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Switches the home-screen icon to an earned one (S62). iOS only for now: each earned icon is an alternate
/// App Icon set in ios/Runner/Assets.xcassets (AppIcon-Peek …), switched by `plix/app_icon` in AppDelegate.swift.
/// Android (activity-alias) isn't built yet, so every call there is a no-op.
class AppIconService {
  AppIconService._();

  static const _channel = MethodChannel('plix/app_icon');

  /// S62 tile key → the iOS icon set. `plix` (the default) is null: iOS goes back to the primary AppIcon.
  static const Map<String, String?> iosSets = {
    'plix': null,
    'peek': 'AppIcon-Peek',
    'blep': 'AppIcon-Blep',
    'wink': 'AppIcon-Wink',
    'dogear': 'AppIcon-DogEar',
    'chill': 'AppIcon-Chill',
    'aww': 'AppIcon-Aww',
  };

  static bool get _ios => !kIsWeb && Platform.isIOS;

  /// Whether this device can switch icons. False off iOS.
  static Future<bool> supported() async {
    if (!_ios) return false;
    try {
      return await _channel.invokeMethod<bool>('supported') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// The S62 key of the icon showing now (`plix` for the default), or null off iOS or when it can't be read.
  static Future<String?> currentKey() async {
    if (!_ios) return null;
    try {
      final name = await _channel.invokeMethod<String>('current');
      for (final e in iosSets.entries) {
        if (e.value == name) return e.key;
      }
      return null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Switches to the icon for [key]. Returns null when it switched (or there's nothing to do off iOS),
  /// otherwise a short error from iOS.
  static Future<String?> set(String key) async {
    if (!_ios) return null;
    if (!iosSets.containsKey(key)) return 'Unknown icon.';
    try {
      return await _channel.invokeMethod<String>('set', iosSets[key]);
    } on PlatformException catch (e) {
      return e.message ?? e.code;
    } on MissingPluginException {
      return 'Icons can’t change on this build.';
    }
  }
}
