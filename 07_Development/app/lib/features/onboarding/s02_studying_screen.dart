import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/courses.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_state.dart';
import '../../ui/spread_tile.dart';
import 'onboarding_frame.dart';

/// S02 · What are you studying? Grid with art, C · Warm cards (Mikky n019). One course only: tapping another tile moves
/// the pick (Mikky 2026-11-09). Search covers every programme; what isn't there can be added.
class S02StudyingScreen extends StatefulWidget {
  const S02StudyingScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S02StudyingScreen> createState() => _S02StudyingScreenState();
}

class _S02StudyingScreenState extends State<S02StudyingScreen> {
  static const int _page = 24;

  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  String? _pick;

  /// The stickers land once, on the first run's first show (n046 A); never in edit, never on the way back.
  late bool _landing = !widget.isEdit;
  int _shown = _page;

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) widget.session.setOnboardingStep('S02');
    if (widget.isEdit && widget.session.chosenSubjects.isNotEmpty) _pick = widget.session.chosenSubjects.first;
    Future<void>.delayed(const Duration(milliseconds: 1200), () => _landing = false);
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 480 && _shown < _list.length) setState(() => _shown += _page);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim();

  List<String> get _list {
    final p = _pick;
    if (_query.isNotEmpty) return PlixCourses.search(_query, own: [if (p != null) p]);
    return [if (p != null && !PlixCourses.popular.contains(p)) p, ...PlixCourses.popular];
  }

  void _save() {
    widget.session.setChosenSubjects([_pick!]);
    widget.isEdit ? context.pop() : context.push(R.s03);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final list = _list;
    final shown = list.take(_shown).toList();
    return OnboardingFrame(
      title: 'What are you studying?',
      lede: 'Pick your course. We’ll show matching notes first.',
      isEdit: widget.isEdit,
      controller: _scroll,
      onSkip: () => context.push(R.s03),
      onContinue: _pick == null ? null : _save,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, 0),
          child: PlixSearchField(hint: 'Search courses', controller: _search, onChanged: (_) => setState(() => _shown = _page)),
        ),
        if (list.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, PlixSpace.s5),
            child: Text(
              _query.isEmpty ? 'Popular' : 'Results for “$_query”',
              style: PlixType.titleSmall.copyWith(color: px.inkMuted),
            ),
          ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(PlixIcons.search, color: px.inkMuted),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No course matches “$_query”.', style: PlixType.bodyLarge.copyWith(color: px.ink)),
                      const SizedBox(height: PlixSpace.s2),
                      Text('Add it as your own.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                      const SizedBox(height: PlixSpace.s5),
                      PlixQuietButton(
                        dark: true,
                        label: 'Add “$_query”',
                        onTap: () => setState(() {
                          _pick = _query;
                          _search.clear();
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        for (var i = 0; i < shown.length; i += 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, 0, PlixSpace.insetScreen, PlixSpace.s4),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _tile(shown[i], i)),
                  const SizedBox(width: PlixSpace.s4),
                  Expanded(child: i + 1 < shown.length ? _tile(shown[i + 1], i + 1) : const SizedBox.shrink()),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static Rect _art(Size s) => const Rect.fromLTWH(PlixSpace.s5 - PlixSpace.s2, PlixSpace.s5 - PlixSpace.s2, PlixSpace.s11, PlixSpace.s11);

  Widget _tile(String name, int i) {
    final on = _pick == name;
    return SpreadTile(
      key: ValueKey(name),
      selected: on,
      onTap: () => setState(() => _pick = on ? null : name),
      semanticLabel: name,
      artRect: _art,
      art: _Land(play: _landing && _query.isEmpty, index: i, child: PlixArt('subjects/${PlixCourses.artOf(name)}')),
      builder: (context, ink, muted) => Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s5 + PlixSpace.s11, PlixSpace.s5, PlixSpace.s5),
            child: Align(alignment: AlignmentDirectional.topStart, child: Text(name, style: PlixType.titleSmall.copyWith(color: ink))),
          ),
          PositionedDirectional(top: PlixSpace.s4, end: PlixSpace.s4, child: TileCheck(on: on)),
        ],
      ),
    );
  }
}

/// One sticker settling in: row by row, the text and the card already there.
class _Land extends StatefulWidget {
  const _Land({required this.play, required this.index, required this.child});

  final bool play;
  final int index;
  final Widget child;

  @override
  State<_Land> createState() => _LandState();
}

class _LandState extends State<_Land> with SingleTickerProviderStateMixin {
  static final int _settle = PlixMotion.stickerSettle.duration.inMilliseconds;
  late final int _delay = 100 + (widget.index ~/ 2) * 40 + (widget.index % 2) * 20;
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null || !widget.play || MediaQuery.disableAnimationsOf(context)) return;
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: _delay + _settle))..forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return widget.child;
    return AnimatedBuilder(
      animation: c,
      builder: (context, child) {
        final double ms = c.value * (_delay + _settle) - _delay;
        final v = PlixMotion.stickerSettle.curve.transform((ms / _settle).clamp(0.0, 1.0));
        return Opacity(
          opacity: (ms / PlixMotion.stateChange.duration.inMilliseconds).clamp(0.0, 1.0),
          child: Transform.rotate(angle: -6 * (1 - v) * math.pi / 180, child: Transform.scale(scale: 1.22 - 0.22 * v, child: child)),
        );
      },
      child: widget.child,
    );
  }
}
