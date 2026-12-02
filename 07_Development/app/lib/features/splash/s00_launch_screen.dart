import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/catalogue_service.dart';
import '../../core/session.dart';
import '../../ui/liquid_logo.dart';
import '../onboarding/s07_setting_up.dart';
import 'plix_lockup.dart';

/// S00 Launch: the returning student's cold start (Mikky, 2026-12-01: "Every time I open the app there should be a start
/// screen that shows the Plix logo shining and/or water filling", then "when they open the app this is what it should
/// show first, this animation" of S01's lockup). A first run keeps S01; coming back from the background shows nothing
/// (this only exists from `main`, so a resume never sees it).
///
/// It is S01 version C "Resolve" ([PlixLockup], same glide, wordmark and exit), with the sticker filling with water
/// before it moves. It starts on exactly the iOS launch screen's frame: the brand ground (neutral.0 light, neutral.950
/// dark) and the untouched symbol, 112 wide, centred, at 16 % (the empty vessel). Then:
/// 1. 0 - 650 ms: the symbol fills with its own colour from the bottom; the wave grows in over the first 150 ms and
///    calms to flat water over the last quarter.
/// 2. 650 - 1150 ms: S01's glide: the full sticker shrinks into its place in the horizontal lockup as the wordmark
///    slides out from behind it (fading in over 710 - 910 ms).
/// 3. 1150 - 1250 ms: the lockup holds (S01's beat).
/// 4. 1250 - 1450 ms: hand-off: the lockup fades and settles to 0.96 (S01's exit, 150 ms) as the ground fades (200 ms),
///    and the app (Explore, Library or the link the phone opened) is already there underneath.
/// If the first Explore load isn't back by 1250 ms it holds at the full lockup, breathing gently, until it is, and leaves
/// by 3 s whatever happens. A tap leaves at once. Remove animations: the faint symbol cross-fades to the still lockup,
/// holds until ready (from 600 ms, at most 3 s), and fades out. No sound.
class PlixLaunch extends StatefulWidget {
  const PlixLaunch({super.key, required this.ready, required this.child, this.themeMode});

  /// Done when the first screen has what it needs (see [warmUp]).
  final Future<void> ready;

  /// The app's own Appearance choice (Settings): Light or Dark wins over the phone's setting (Mikky, 2026-12-01).
  final ThemeMode? themeMode;

  /// The app, built and loading underneath from the first frame.
  final Widget child;

  /// The symbol's width: the iOS launch screen's LaunchImage and S01's opening frame.
  static const double symbolWidth = PlixSpace.s14 * 1.4;

  // Timeline (ms).
  static const int fillMs = 650, holdMs = 100, exitMs = 200, capMs = 3000, breathMs = 1800;
  static const int settledMs = fillMs + PlixLockup.glideMs + holdMs;
  static const int reducedFadeMs = 250, reducedHoldMs = 600;

  /// Starts what the first screen will ask for, so it can take the same answer: Explore's course wall, through the
  /// same hand-off S07 uses ([CatalogueService.prefetchCourses]). Library, a link, or nothing picked yet: nothing to wait for.
  static Future<void> warmUp(AppSession s) {
    if (s.documentCount > 0 || s.pendingLink != null || !S07SettingUp.hasWork(s)) return Future<void>.value();
    return CatalogueService.instance
        .prefetchCourses(
          departmentId: s.chosenDepartmentId,
          departmentName: s.chosenDepartment,
          level: s.chosenLevel,
          institutionId: s.chosenInstitutionId,
          semester: s.chosenSemester,
        )
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  State<PlixLaunch> createState() => _PlixLaunchState();
}

class _PlixLaunchState extends State<PlixLaunch> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _t = Duration.zero;
  int? _exitAt;
  bool _ready = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    widget.ready.then((_) => _ready = true, onError: (Object _) => _ready = true);
    _ticker.start();
  }

  bool get _reduce => MediaQueryData.fromView(View.of(context)).disableAnimations;

  void _tick(Duration t) {
    final ms = t.inMilliseconds;
    if (_exitAt == null) {
      final settled = _reduce ? PlixLaunch.reducedHoldMs : PlixLaunch.settledMs;
      if ((ms >= settled && _ready) || ms >= PlixLaunch.capMs - PlixLaunch.exitMs) _exitAt = ms;
    }
    final exitAt = _exitAt;
    if (exitAt != null && ms >= exitAt + PlixLaunch.exitMs) {
      _ticker.stop();
      setState(() => _gone = true);
      return;
    }
    setState(() => _t = t);
  }

  void _skip() {
    _exitAt ??= _t.inMilliseconds;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        widget.child,
        // Above MaterialApp, so it brings its own media query and text direction.
        if (!_gone)
          MediaQuery.fromView(
            view: View.of(context),
            child: Directionality(textDirection: TextDirection.ltr, child: Builder(builder: _overlay)),
          ),
      ],
    );
  }

  Widget _overlay(BuildContext context) {
    final mq = MediaQuery.of(context);
    final dark = switch (widget.themeMode) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      _ => mq.platformBrightness == Brightness.dark,
    };
    final reduce = mq.disableAnimations;
    final ms = _t.inMilliseconds.toDouble();
    final exitAt = _exitAt;
    final out = exitAt == null ? 0.0 : ((ms - exitAt) / PlixLaunch.exitMs).clamp(0.0, 1.0);
    final lockOut = exitAt == null ? 0.0 : Curves.easeOut.transform(((ms - exitAt) / PlixLockup.exitMs).clamp(0.0, 1.0));

    final Widget logo;
    if (reduce) {
      // Remove animations: the launch screen's faint symbol cross-fades to the still lockup, nothing moves.
      final on = (ms / PlixLaunch.reducedFadeMs).clamp(0.0, 1.0);
      logo = Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
        Opacity(
          opacity: 1 - on,
          child: const Opacity(
            opacity: LiquidLogo.emptyOpacity,
            child: PlixSymbol(size: PlixLaunch.symbolWidth * PlixSymbol.aspect),
          ),
        ),
        Opacity(opacity: on * (1 - lockOut), child: PlixLockup(dark: dark, glide: 1, word: 1)),
      ]);
    } else {
      final f = (ms / PlixLaunch.fillMs).clamp(0.0, 1.0);
      // the wave grows in (so the first frame is the launch screen's flat, empty vessel) and settles as it fills
      final calm = math.min(ms / 150, 1.0) * (1 - Curves.easeOut.transform(((f - 0.75) / 0.25).clamp(0.0, 1.0)));
      final g = ((ms - PlixLaunch.fillMs) / PlixLockup.glideMs).clamp(0.0, 1.0);
      final w = ((ms - PlixLaunch.fillMs - PlixLockup.wordDelayMs) / PlixLockup.wordMs).clamp(0.0, 1.0);
      // waiting at the full lockup: a slow, small breath (1 -> 1.02 -> 1), easing in from the hold
      final waiting = ms - PlixLaunch.settledMs;
      final breath = waiting <= 0 ? 0.0 : 0.02 * (0.5 - 0.5 * math.cos(2 * math.pi * waiting / PlixLaunch.breathMs));
      logo = Opacity(
        opacity: 1 - lockOut,
        child: Transform.scale(
          scale: (1 + breath) * (1 - (1 - PlixLockup.exitScale) * lockOut),
          child: PlixLockup(
            dark: dark,
            glide: PlixLockup.glideCurve.transform(g),
            word: PlixLockup.wordCurve.transform(w),
            level: const Cubic(0.3, 0, 0.2, 1).transform(f),
            phase: (ms / 1100) % 1,
            calm: calm,
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: IgnorePointer(
        ignoring: exitAt != null, // the app answers touches as soon as the hand-off starts
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: Opacity(
            opacity: 1 - Curves.easeOut.transform(out),
            child: ColoredBox(
              // The approved grounds for the S1 symbol (logo-colourways.json): neutral.0 light, neutral.950 dark.
              color: dark ? PlixPalette.neutral950 : PlixPalette.neutral0,
              child: BlockSemantics(
                child: Semantics(
                  label: 'Plix',
                  image: true,
                  child: Center(child: logo),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
