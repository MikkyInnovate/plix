import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/spread_tile.dart';
import 'onboarding_frame.dart';

/// S03 · What are you looking for? Offset rows (Mikky n039 B): four tiles split 3+2 then 2+3, in S02's tile language.
class S03LookingForScreen extends StatefulWidget {
  const S03LookingForScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S03LookingForScreen> createState() => _S03LookingForScreenState();
}

class _S03LookingForScreenState extends State<S03LookingForScreen> {
  static const _options = [
    ('past-questions', 'Past questions'),
    ('lecture-notes', 'Lecture notes'),
    ('textbooks', 'Textbooks'),
    ('study-materials', 'Study materials'),
  ];

  late final Set<String> _picked = {
    if (widget.isEdit)
      for (final o in _options)
        if (widget.session.chosenLookingFor.contains(o.$2)) o.$2,
  };

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) widget.session.setOnboardingStep('S03');
  }

  void _next() {
    widget.session.setChosenLookingFor(_picked.toList());
    widget.isEdit ? context.pop() : context.push(R.s04);
  }

  @override
  Widget build(BuildContext context) {
    Widget row(int a, int b, int fa, int fb) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: fa, child: _tile(_options[a])),
              const SizedBox(width: PlixSpace.s4),
              Expanded(flex: fb, child: _tile(_options[b])),
            ],
          ),
        );
    return OnboardingFrame(
      title: 'What are you looking for?',
      lede: 'Pick as many as you like.',
      isEdit: widget.isEdit,
      backTo: R.s02,
      onSkip: () => context.push(R.s04),
      onContinue: _picked.isEmpty ? null : _next,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, 0),
          child: Column(children: [row(0, 1, 3, 2), const SizedBox(height: PlixSpace.s4), row(2, 3, 2, 3)]),
        ),
      ],
    );
  }

  static Rect _art(Size s) => const Rect.fromLTWH(PlixSpace.s5 - PlixSpace.s2, PlixSpace.s5, PlixSpace.s13, PlixSpace.s13);

  Widget _tile((String, String) o) {
    final on = _picked.contains(o.$2);
    return SpreadTile(
      selected: on,
      onTap: () => setState(() => on ? _picked.remove(o.$2) : _picked.add(o.$2)),
      semanticLabel: o.$2,
      artRect: _art,
      art: PlixArt('looking-for/${o.$1}'),
      builder: (context, ink, muted) => Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s5 + PlixSpace.s13 + PlixSpace.s4, PlixSpace.s5, PlixSpace.s5),
            child: Align(alignment: AlignmentDirectional.topStart, child: Text(o.$2, style: PlixType.titleSmall.copyWith(color: ink))),
          ),
          PositionedDirectional(top: PlixSpace.s4, end: PlixSpace.s4, child: TileCheck(on: on)),
        ],
      ),
    );
  }
}
