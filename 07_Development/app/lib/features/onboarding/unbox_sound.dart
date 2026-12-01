import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The S07 'open' sound, relative to `assets/`. Swap the file here (and its pubspec entry) to change it.
/// The current file is a placeholder synthesised by `assets/sounds/make_unbox_sound.py`.
const String kUnboxSound = 'sounds/unbox_open.mp3';

/// S07's one sound, played on the frame the tape comes off.
///
/// It is a UI sound, so it never takes over the phone's audio: on iOS it plays in the ambient category (the
/// silent switch and the ringer mute it, music keeps playing underneath); on Android it's a sonification sound
/// that asks for no audio focus. Every failure is swallowed: a missing sound must never break the unboxing.
class UnboxSound {
  AudioPlayer? _player;
  bool _ready = false;

  /// Widget tests have no audio plugin, and its event channel reports a hard error there.
  static bool get _enabled => !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  static final AudioContext _context = AudioContext(
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
  );

  /// Loads the sound while the box is still sealed, so the pop lands on the frame the tape comes off.
  Future<void> load() async {
    if (!_enabled || _player != null) return;
    try {
      final p = _player = AudioPlayer();
      await p.setAudioContext(_context);
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume(0.8);
      await p.setSource(AssetSource(kUnboxSound));
      _ready = true;
    } catch (e) {
      debugPrint('S07 sound unavailable: $e');
    }
  }

  void play() {
    final p = _player;
    if (!_ready || p == null) return;
    unawaited(p.resume().catchError((Object e) => debugPrint('S07 sound failed: $e')));
  }

  void dispose() {
    final p = _player;
    _player = null;
    _ready = false;
    if (p != null) unawaited(p.dispose().catchError((Object _) {}));
  }
}
