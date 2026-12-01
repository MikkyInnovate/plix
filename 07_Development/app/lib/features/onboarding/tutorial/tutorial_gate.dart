import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../guide/guide_progress.dart';

/// Whether the sign-up tutorial (09_Launch/picks/signup-tutorial.html, version A · Animated story, Mikky's pick) still
/// has to play. It plays once, ever, between S07's setting-up moment and Explore; Settings → Testing → Replay tutorial
/// and Settings → How Plix works play it again on purpose.
///
/// Like the guide's card, it only plays in a real app run: main loads [GuideProgress] at launch and widget tests never
/// do, so other screens' tests still land on Explore after S07. Tests of the tutorial itself set [debugEligible].
abstract final class TutorialGate {
  static const key = 'tutorial_seen';

  /// Overrides the "real app run" check in tests (true: behave as if launched by main).
  @visibleForTesting
  static bool? debugEligible;

  /// A real app run (or a test that says so).
  static bool get eligible => debugEligible ?? GuideProgress.instance.loaded;

  /// True when this phone hasn't seen the tutorial yet. A stuck or failing read counts as seen: nobody is held up.
  static Future<bool> shouldShow() async {
    if (!eligible) return false;
    try {
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(milliseconds: 400));
      return !(prefs.getBool(key) ?? false);
    } catch (_) {
      return false;
    }
  }

  /// Called as soon as the tutorial opens, so quitting the app half way doesn't bring it back.
  static Future<void> markSeen() async {
    try {
      (await SharedPreferences.getInstance()).setBool(key, true);
    } catch (_) {}
  }

  /// Settings → Testing → Replay onboarding: the first run again, tutorial included.
  static Future<void> reset() async {
    try {
      (await SharedPreferences.getInstance()).remove(key);
    } catch (_) {}
  }
}
