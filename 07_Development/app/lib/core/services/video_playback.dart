import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/models.dart';
import 'material_download_service.dart';
import 'open_tracker.dart';
import 'resource_file_type.dart';

/// Plays a library video full screen with the platform's own controls.
///
/// iPhone: AVPlayerViewController through the "plix/quicklook" channel's `playUrl` (ios/Runner/AppDelegate.swift). A
/// downloaded copy plays from disk; otherwise it streams from the signed R2 URL, so a 200 MB lecture starts in seconds
/// instead of downloading first. Android: the signed URL goes to the system's video player (or browser) by intent.
/// Every play counts as an open (OpenTracker), as documents do.
abstract final class VideoPlayback {
  static const MethodChannel _channel = MethodChannel('plix/quicklook');

  static bool get _ios => !kIsWeb && Platform.isIOS;

  /// Plays [res]. Completes when the player closes (iPhone) or has been handed off (Android): true if it played or was
  /// handed off, false if it couldn't (offline, no file, nothing to play it with).
  static Future<bool> play(PlixResource res, {File? downloaded}) async {
    if (_ios) {
      try {
        downloaded ??= await MaterialDownloadService.getCachedFile(res.id);
      } catch (_) {}
    }
    if (_ios && downloaded != null && downloaded.existsSync()) {
      // Downloads are saved as <id>.pdf whatever they are; AVPlayer goes by the name too.
      final typed = await ResourceFileType.typedCopy(downloaded, ResourceFileKind.video, name: res.title);
      if (await _play(typed.path)) {
        OpenTracker.recordOpen(res.id, title: res.title, video: true);
        return true;
      }
    }
    final info = await MaterialDownloadService.getDownloadInfo(res.id);
    final url = info?['url'] as String?;
    if (url == null || url.isEmpty) return false;
    final ok = _ios ? await _play(url) : await _handOff(url);
    if (ok) OpenTracker.recordOpen(res.id, title: res.title, video: true); // never blocks
    return ok;
  }

  /// [urlOrPath]: an https URL (streamed) or an absolute file path.
  static Future<bool> _play(String urlOrPath) async {
    try {
      return await _channel.invokeMethod<bool>('playUrl', urlOrPath) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _handOff(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      // A video app first; a browser plays it too when there's none.
      if (await launchUrl(uri, mode: LaunchMode.externalNonBrowserApplication)) return true;
    } catch (_) {}
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
