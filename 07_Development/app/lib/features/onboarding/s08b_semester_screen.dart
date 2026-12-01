import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import 'onboarding_frame.dart';
import 'widgets/semester_slider.dart';

/// S08b Which semester? (Mikky, 2026-11-30). After the level: the course wall then shows this semester's courses.
/// Also opened from Me with ?edit=1. Skip keeps both semesters. The pick is a segmented slider (Mikky 2026-12-01, version C
/// of 09_Launch/picks/semester.html): "1st · 2nd · Both" on a pill, the pick big above it, popping in on each change.
class S08bSemesterScreen extends StatefulWidget {
  const S08bSemesterScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S08bSemesterScreen> createState() => _S08bSemesterScreenState();
}

class _S08bSemesterScreenState extends State<S08bSemesterScreen> {
  String? _pick;

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) widget.session.setOnboardingStep('S08b');
    if (widget.isEdit) _pick = widget.session.chosenSemester;
  }

  void _done({required bool answered}) {
    final s = widget.session;
    if (answered && _pick != null) s.setChosenSemester(_pick!);
    if (widget.isEdit) return context.pop();
    final welcome = !s.welcomeSeen;
    s.finishOnboarding();
    welcome ? context.push(R.s07) : context.go(R.s30);
  }

  static const _keys = ['1', '2', ''];
  bool _touched = false;

  int get _index {
    final i = _keys.indexOf(_pick ?? '');
    return i < 0 ? 2 : i;
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      title: 'Which semester?',
      lede: 'Drag to yours. We’ll show its courses first.',
      isEdit: widget.isEdit,
      backTo: R.s08,
      scrolls: false,
      onSkip: () => _done(answered: false),
      onContinue: _pick == null ? null : () => _done(answered: true),
      children: [
        SemesterSlider(
          index: _index,
          touched: _touched || _pick != null,
          onChanged: (i) => setState(() {
            _pick = _keys[i];
            _touched = true;
          }),
        ),
      ],
    );
  }
}
