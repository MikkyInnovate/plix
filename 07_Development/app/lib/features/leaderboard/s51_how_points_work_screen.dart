import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../data/models/models.dart';
import '../../ui/plix_art.dart';

/// S51 · How points work, C · Board (Mikky n060): five Tags land in the hero meter once and it pays the point; each rule is
/// a tile. Rules from PRD FR-LDB-02/03/04, words from the voice deck §4.11. The Tags are examples, not people.
class S51HowPointsWorkScreen extends StatefulWidget {
  const S51HowPointsWorkScreen({super.key});

  @override
  State<S51HowPointsWorkScreen> createState() => _S51HowPointsWorkScreenState();
}

class _S51HowPointsWorkScreenState extends State<S51HowPointsWorkScreen> {
  static const _openers = [
    PlixProfile(handle: '@tolu', emoji: '🐝', colorId: 'butter'),
    PlixProfile(handle: '@ade', emoji: '🍊', colorId: 'coral'),
    PlixProfile(handle: '@kemi', emoji: '🧪', colorId: 'teal'),
    PlixProfile(handle: '@chidi', emoji: '🐢', colorId: 'aqua'),
    PlixProfile(handle: '@wanjiru', emoji: '🎻', colorId: 'iris'),
  ];

  // One Tag every 420 ms once the push has landed, then the point (S51 index.html `play`).
  static const int _lead = 450, _beat = 420, _pay = 250;

  int _filled = 0;
  bool _paid = false;
  final List<Timer> _timers = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timers.isNotEmpty || _paid) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _filled = _openers.length;
      _paid = true;
      return;
    }
    for (var i = 0; i < _openers.length; i++) {
      _timers.add(Timer(Duration(milliseconds: _lead + i * _beat), () => setState(() => _filled = i + 1)));
    }
    _timers.add(Timer(Duration(milliseconds: _lead + _openers.length * _beat + _pay), () => setState(() => _paid = true)));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final title = PlixType.titleSmall.copyWith(color: px.ink);
    final body = PlixType.bodyMedium.copyWith(color: px.inkMuted);

    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(0, PlixSpace.s5, 0, PlixSpace.s4),
          child: Semantics(header: true, child: Text(t, style: PlixType.titleMedium.copyWith(color: px.ink))),
        );
    Widget tile(List<Widget> children, {Widget? lead}) {
      final col = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, c) in children.indexed) ...[if (i > 0) const SizedBox(height: PlixSpace.s3), c],
        ],
      );
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(PlixSpace.s6),
        decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
        child: lead == null ? col : Row(children: [lead, const SizedBox(width: PlixSpace.s6), Expanded(child: col)]),
      );
    }

    Widget pair(Widget a, Widget b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Expanded(child: a), const SizedBox(width: PlixSpace.s4), Expanded(child: b)],
          ),
        );
    Widget disc(IconData icon, [Color? ground]) => Container(
          width: PlixSpace.s10,
          height: PlixSpace.s10,
          decoration: BoxDecoration(color: ground ?? px.surface, shape: BoxShape.circle),
          child: Icon(icon, size: PlixIcon.md, color: px.ink),
        );
    Widget step(int n) {
      final cs = Theme.of(context).colorScheme;
      return Container(
        width: PlixSpace.s8,
        height: PlixSpace.s8,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: cs.inverseSurface, shape: BoxShape.circle),
        child: Text('$n', style: PlixType.labelMedium.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular)),
      );
    }

    Widget rule(IconData icon, String t, String b) => Padding(
          padding: const EdgeInsets.only(bottom: PlixSpace.s6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              disc(icon, px.surfaceContainerLow),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t, style: title),
                    if (b.isNotEmpty) ...[const SizedBox(height: PlixSpace.s1), Text(b, style: body)],
                  ],
                ),
              ),
            ],
          ),
        );
    Widget sub(String t) => Padding(
          padding: const EdgeInsets.only(top: PlixSpace.s6, bottom: PlixSpace.s5),
          child: Text(t, style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
        );
    const gap = SizedBox(height: PlixSpace.s4);

    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Back to Top contributors', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
        titleSpacing: PlixC.appBarTitleGap,
        title: Text('How points work', style: PlixType.headlineSmall.copyWith(color: px.ink)),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixNavDock.listBottomPad(context)),
        children: [
          tile([
            _Meter(openers: _openers, filled: _filled, paid: _paid),
            const SizedBox(height: PlixSpace.s2),
            Text('5 people = 1 point', style: PlixType.headlineSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
            Text('You earn a point when 5 people open something you shared.', style: body),
          ]),
          head('How a point is earned'),
          tile(
            [step(1), Text('Publish something that helped you', style: title), Text('Notes, past questions or a handout, from your Library.', style: body)],
            lead: const PlixArt('plane', width: PlixSpace.s13, height: PlixSpace.s13),
          ),
          gap,
          pair(
            tile([step(2), Text('It goes live', style: title), Text('After review, or after 7 days live with no upheld report.', style: body)]),
            tile([step(3), Text('5 different people open it', style: title), Text('That’s 1 point. Each resource earns 1 point.', style: body)]),
          ),
          head('Fair play'),
          tile([
            const _OnceFigure(),
            Text('Each person counts once', style: title),
            Text('Opening it again, or on two phones, still counts as one.', style: body),
          ]),
          gap,
          tile([
            disc(PhosphorIconsRegular.prohibit),
            Text('New phones that only open one person’s work don’t count', style: title),
            Text('This keeps the wall fair for everyone.', style: body),
          ]),
          gap,
          pair(
            tile([
              const PlixArt('copies', width: PlixSpace.s13, height: PlixSpace.s13),
              Text('Copies don’t earn points', style: title),
              Text('If someone already shared it, the first one keeps the point.', style: body),
            ]),
            tile([
              const PlixArt('removed', width: PlixSpace.s13, height: PlixSpace.s13),
              Text('Removed resources lose their point', style: title),
              Text('If moderators remove something, its point goes too.', style: body),
            ]),
          ),
          gap,
          tile([
            disc(PlixIcons.globe),
            Text('Making it private keeps the point', style: title),
            Text('The people it already helped still count.', style: body),
          ]),
          head('This month and all time'),
          pair(
            tile([Text('This month', style: title), Text('Counts points earned since the 1st.', style: body)]),
            tile([Text('All time', style: title), Text('Counts every point you’ve earned.', style: body)]),
          ),
          const SizedBox(height: PlixSpace.s6),
          head('Why something needs a fix or is removed'),
          Text('We always tell you which reason applies, and what to change when it can be fixed.', style: body),
          sub('Needs a fix'),
          rule(PlixIcons.edit, 'Details are missing or wrong', 'Like the course code, subject or university. Fix them, then publish again.'),
          rule(PlixIcons.scan, 'Pages are hard to read', 'Scan blurry or dark pages again, then publish again.'),
          sub('Removed'),
          rule(PhosphorIconsRegular.copyright, 'Copyright, or it’s being sold', 'If it’s sold, it can’t be shared here.'),
          rule(PhosphorIconsRegular.user, 'Personal information', 'Someone’s phone number, address or ID.'),
          rule(PhosphorIconsRegular.prohibit, 'Unsafe or offensive', ''),
          rule(PlixIcons.files, 'Duplicate or spam', 'If it is already on Plix, the first one stays.'),
          Text('A removed resource loses its point.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        ],
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({required this.openers, required this.filled, required this.paid});

  final List<PlixProfile> openers;
  final int filled;
  final bool paid;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: '$filled of 5 people opened it${paid ? ', 1 point' : ''}',
      image: true,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < openers.length; i++) ...[
              if (i > 0) const SizedBox(width: PlixSpace.s2),
              _Slot(person: i < filled ? openers[i] : null, size: PlixSpace.s10),
            ],
            const SizedBox(width: PlixSpace.s4),
            Text('=', style: PlixType.titleLarge.copyWith(color: px.inkMuted)),
            const SizedBox(width: PlixSpace.s4),
            AnimatedContainer(
              duration: PlixMotion.stateChange.duration,
              curve: PlixMotion.stateChange.curve,
              width: PlixSpace.s10,
              height: PlixSpace.s10,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: paid ? cs.inverseSurface : px.surface, shape: BoxShape.circle),
              child: Text('1', style: PlixType.titleMedium.copyWith(color: paid ? cs.onInverseSurface : px.inkMuted)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Tag-corner slot; the Tag that fills it settles in.
class _Slot extends StatelessWidget {
  const _Slot({required this.person, required this.size});

  final PlixProfile? person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final p = person;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.tag(size))),
      child: p == null
          ? null
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              duration: PlixMotion.stickerSettle.duration,
              curve: PlixMotion.stickerSettle.curve,
              builder: (context, v, child) => Opacity(
                opacity: (v * 3).clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.5 + 0.5 * v, child: child),
              ),
              child: PlixTagAvatar(emoji: p.emoji, color: PlixTagColors.byId(p.colorId), handle: p.handle, size: size),
            ),
    );
  }
}

/// The same Tag twice fills one slot.
class _OnceFigure extends StatelessWidget {
  const _OnceFigure();

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    Widget tag() => PlixTagAvatar(emoji: '🐝', color: PlixTagColors.butter, handle: '@tolu', size: PlixSpace.s9);
    Widget slot([Widget? child]) => Container(
          width: PlixSpace.s9,
          height: PlixSpace.s9,
          margin: const EdgeInsets.only(left: PlixSpace.s2),
          decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.tag(PlixSpace.s9))),
          child: child,
        );
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            tag(),
            const SizedBox(width: PlixSpace.s2),
            tag(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s3),
              child: Icon(PhosphorIconsRegular.arrowRight, size: PlixIcon.sm, color: px.inkMuted),
            ),
            slot(tag()),
            for (var i = 0; i < 4; i++) slot(),
          ],
        ),
      ),
    );
  }
}
