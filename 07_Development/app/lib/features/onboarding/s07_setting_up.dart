import 'dart:async';

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/catalogue_service.dart';
import '../../core/session.dart';
import '../../ui/liquid_logo.dart';

/// S07's last beat (Mikky, 2026-12-01: "Plix is setting things up"): after Start exploring or Skip, a calm moment that
/// lasts exactly as long as Explore's real first load, the student's course wall, with a floor so it never flashes and a
/// ceiling so a slow network never holds anyone here. The load is handed to Explore through
/// [CatalogueService.prefetchCourses], so Explore doesn't ask again (if it's still in flight at the ceiling, Explore
/// waits on the same request).
///
/// One line steps through what is really happening: "Finding Biochemistry at OAU…" while the courses load, the count
/// when they arrive, then "Ready". Remove animations: the line cross-fades, nothing moves. No sound.
class S07SettingUp extends StatefulWidget {
  const S07SettingUp({super.key, required this.session, required this.onDone});

  final AppSession session;
  final VoidCallback onDone;

  /// True when there is a real first load to wait for (a school and a level are picked). Otherwise Explore asks for
  /// them itself, and there is nothing to set up.
  static bool hasWork(AppSession s) => s.chosenInstitutionId.isNotEmpty && s.chosenLevel.trim().isNotEmpty;

  static const Duration minimum = Duration(milliseconds: 900), maximum = Duration(seconds: 4);

  @override
  State<S07SettingUp> createState() => _S07SettingUpState();
}

class _S07SettingUpState extends State<S07SettingUp> with TickerProviderStateMixin {
  /// Drives the water's wave (one slow loop).
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  /// How full the Plix symbol is: follows the real stages (finding → found → ready). Mikky, 2026-12-01: "the Plix
  /// logo, like water filling it up".
  late final AnimationController _fill = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  void _fillTo(double v) => _fill.animateTo(v, curve: Curves.easeOutCubic);
  final Stopwatch _clock = Stopwatch()..start();
  Timer? _ceiling;
  String _line = '';
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    final course = s.chosenDepartment.trim();
    _line = course.isEmpty ? 'Finding your courses…' : 'Finding $course…';
    _school().then((school) {
      if (!mounted || school.isEmpty || _line.startsWith('Ready')) return;
      if (_line.startsWith('Finding')) setState(() => _line = course.isEmpty ? 'Finding your courses at $school…' : 'Finding $course at $school…');
    });
    _ceiling = Timer(S07SettingUp.maximum, _finish);
    _fillTo(0.22);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      _bob.repeat();
    }
  }

  /// The school's short name (OAU, UNILAG) when the catalogue knows it.
  Future<String> _school() async {
    final s = widget.session;
    try {
      final list = await CatalogueService.instance.getInstitutions();
      for (final u in list) {
        if (u.id == s.chosenInstitutionId) return u.short.trim().isNotEmpty ? u.short.trim() : u.name;
      }
    } catch (_) {}
    return s.chosenUniversity;
  }

  Future<void> _load() async {
    final s = widget.session;
    var found = -1;
    try {
      final courses = await CatalogueService.instance.prefetchCourses(
        departmentId: s.chosenDepartmentId,
        departmentName: s.chosenDepartment,
        level: s.chosenLevel,
        institutionId: s.chosenInstitutionId,
        semester: s.chosenSemester,
      );
      found = courses.length;
    } catch (_) {}
    if (!mounted || _done) return;
    // A fast network still lets the first line be read before it changes.
    final read = PlixDurations.longer - _clock.elapsed;
    if (read > Duration.zero) await Future<void>.delayed(read);
    if (!mounted || _done) return;
    // Say what came back, briefly, then Ready. Both only if there's time left before the ceiling.
    if (found > 0) {
      setState(() => _line = found == 1 ? '1 course found' : '$found courses found');
      _fillTo(0.7);
      await Future<void>.delayed(PlixDurations.longer);
      if (!mounted || _done) return;
    }
    setState(() => _line = 'Ready');
    _fillTo(1);
    final wait = S07SettingUp.minimum - _clock.elapsed;
    await Future<void>.delayed(wait > PlixDurations.long ? wait : PlixDurations.long);
    _finish();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _ceiling?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _ceiling?.cancel();
    _bob.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = reduce ? PlixMotion.reduced : PlixMotion.stateChange;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: AnimatedBuilder(
                animation: Listenable.merge([_bob, _fill]),
                builder: (context, _) => LiquidLogo(level: _fill.value, phase: reduce ? 0 : _bob.value, still: reduce),
              ),
            ),
            const SizedBox(height: PlixSpace.s8),
            Semantics(
              liveRegion: true,
              child: AnimatedSwitcher(
                duration: motion.duration,
                // The old line is gone before the new one arrives, so two lines never overlap.
                switchInCurve: Interval(0.4, 1, curve: motion.curve),
                switchOutCurve: Interval(0.4, 1, curve: motion.curve),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: reduce
                      ? child
                      : SlideTransition(position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a), child: child),
                ),
                child: Text(
                  _line,
                  key: ValueKey(_line),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PlixType.titleMedium.copyWith(color: _line == 'Ready' ? px.ink : px.inkMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
