import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../annotate/annotate.dart';
import '../../../../ui/plix_snack.dart';
import 'switcher_deck.dart';
import 'switcher_filmstrip.dart';
import 'switcher_page_map.dart';

/// The three S32 page switchers on trial (Mikky, 2026-12-01: the thumbnail row is "too basic, something better").
/// A is the default; test builds (`annotateOn`) cycle it with a long-press on the switcher, and the choice is kept.
/// Release builds never change it.
enum PreviewSwitcherLook {
  /// The preview pages are a fanned stack of paper; a flick sends the top page off; the rest of the document is the
  /// deck's thickness.
  a('A', 'Fanned deck', PlixSpace.s9),

  /// A scrubbable reel of every page; the one under the centre lifts like a loupe; locked pages are blurred.
  b('B', 'Filmstrip', PlixSpace.s14 + PlixSpace.s7),

  /// A map of every page slot, the previewable ones as real thumbnails, the rest as outlines.
  c('C', 'Page map', PlixSpace.s14 + PlixSpace.s5);

  const PreviewSwitcherLook(this.letter, this.label, this.footHeight);
  final String letter;
  final String label;

  /// The room the switcher takes under the preview, padding included.
  final double footHeight;

  PreviewSwitcherLook get next => PreviewSwitcherLook.values[(index + 1) % PreviewSwitcherLook.values.length];
}

/// The look in use. Only the test-build picker changes it.
final ValueNotifier<PreviewSwitcherLook> previewSwitcherLook = ValueNotifier(PreviewSwitcherLook.a);

const String _prefKey = 'preview_switcher_look';
bool _restored = false;

/// Test builds: puts back the look picked last time. Cheap to call more than once.
void restorePreviewSwitcherLook() {
  if (!annotateOn || _restored) return;
  _restored = true;
  SharedPreferences.getInstance().then((p) {
    final name = p.getString(_prefKey);
    for (final l in PreviewSwitcherLook.values) {
      if (l.name == name) previewSwitcherLook.value = l;
    }
  }).ignore();
}

/// Test builds only: moves to the next switcher, says so and keeps it. Returns false (and does nothing) otherwise.
bool cyclePreviewSwitcherLook(BuildContext context) {
  if (!annotateOn) return false;
  final next = previewSwitcherLook.value.next;
  previewSwitcherLook.value = next;
  HapticFeedback.selectionClick();
  showPlixSnack(context, 'Switcher ${next.letter} · ${next.label}');
  SharedPreferences.getInstance().then((p) => p.setString(_prefKey, next.name)).ignore();
  return true;
}

/// What every switcher is told about the resource and how to move the preview.
class SwitcherModel {
  const SwitcherModel({
    required this.shown,
    required this.total,
    required this.current,
    required this.thumb,
    required this.onPick,
    required this.onShow,
    required this.onLocked,
  });

  /// Pages in the preview (up to 3). The rest of [total] come with the download.
  final int shown;

  /// Every page in the document (the resource's page_count), never fewer than [shown].
  final int total;

  int get more => math.max(0, total - shown);

  /// What a screen reader says for slide [i] of the preview ([shown] is the "more pages" slide).
  String slideValue(int i) => i < shown ? 'Page ${i + 1} of $total' : 'Pages ${shown + 1} to $total, in the download';

  /// What a screen reader says for page [i] of the document.
  String pageValue(int i) => i < shown ? 'Page ${i + 1} of $total, in the preview' : 'Page ${i + 1} of $total, comes with the download';

  /// The preview's slide on show, from 0; [shown] is the "N more pages" slide.
  final ValueListenable<int> current;

  /// A small real page from the preview's cache (no download of its own).
  final Widget Function(BuildContext context, int page) thumb;

  /// To slide [i] of the preview; on the slide already showing, opens the reader.
  final ValueChanged<int> onPick;

  /// To slide [i] of the preview and nothing more (a scrub passing over it); [shown] is the "more pages" slide.
  final ValueChanged<int> onShow;

  /// A page past the preview was asked for: nudge toward Download. [page] is from 0.
  final ValueChanged<int> onLocked;
}

/// The switcher in the look on trial, sized to [PreviewSwitcherLook.footHeight]. A's deck is the stage itself
/// ([PreviewDeck]); its foot is only the line under it.
class PreviewSwitcher extends StatelessWidget {
  const PreviewSwitcher({super.key, required this.look, required this.model});

  final PreviewSwitcherLook look;
  final SwitcherModel model;

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (look) {
      PreviewSwitcherLook.a => DeckFoot(model: model),
      PreviewSwitcherLook.b => FilmstripSwitcher(model: model),
      PreviewSwitcherLook.c => PageMapSwitcher(model: model),
    };
    final sized = SizedBox(height: look.footHeight, child: body);
    if (!annotateOn) return sized;
    return GestureDetector(onLongPress: () => cyclePreviewSwitcherLook(context), child: sized);
  }
}

/// A page that comes with the download: paper with the shape of words, too soft to read, and no real content (nothing
/// past the preview is fetched or drawn). Paper is white in both themes.
class LockedPaper extends StatelessWidget {
  const LockedPaper({super.key, this.seed = 0, this.lock = true});

  final int seed;
  final bool lock;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: PlixPalette.grey0, child: CustomPaint(painter: _GhostLines(seed))),
        if (lock)
          const Center(child: Icon(PhosphorIconsFill.lockSimple, size: PlixSpace.s5, color: PlixPalette.grey500)),
      ],
    );
  }
}

class _GhostLines extends CustomPainter {
  const _GhostLines(this.seed);

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final double m = size.width * 0.14;
    final double step = math.max(2.5, size.height / 13);
    final paint = Paint()
      ..color = PlixPalette.grey200
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(0.6, size.width / 40));
    final double bar = math.max(1.2, step * 0.42);
    var y = m * 1.1;
    var i = 0;
    while (y < size.height - m) {
      // A short heading line, then body lines of uneven length, different for each page.
      final double frac = i == 0 ? 0.45 : 0.62 + 0.38 * (((seed * 7 + i * 13) % 10) / 10);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(m, y, (size.width - m * 2) * frac, bar), Radius.circular(bar / 2)),
        paint,
      );
      y += step * (i == 0 ? 1.6 : 1);
      i++;
    }
  }

  @override
  bool shouldRepaint(_GhostLines old) => old.seed != seed;
}

/// White paper's edge, so a page reads on the white light-theme stage and on the dark one alike.
Color paperEdge(BuildContext context) => Theme.of(context).brightness == Brightness.light ? PlixPalette.grey200 : PlixPalette.grey700;

/// Download's nudge (a locked page was asked for): the button swells once and settles, with a light tap. Remove
/// animations: a short dim and back.
class NudgePulse extends StatefulWidget {
  const NudgePulse({super.key, required this.trigger, required this.child});

  final Listenable trigger;
  final Widget child;

  @override
  State<NudgePulse> createState() => _NudgePulseState();
}

class _NudgePulseState extends State<NudgePulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: PlixDurations.settle);

  @override
  void initState() {
    super.initState();
    widget.trigger.addListener(_go);
  }

  @override
  void didUpdateWidget(NudgePulse old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) {
      old.trigger.removeListener(_go);
      widget.trigger.addListener(_go);
    }
  }

  @override
  void dispose() {
    widget.trigger.removeListener(_go);
    _c.dispose();
    super.dispose();
  }

  void _go() {
    if (!mounted) return;
    plixHaptic(PlixHaptic.light);
    _c.duration = MediaQuery.disableAnimationsOf(context) ? PlixMotion.reduced.duration * 2 : PlixDurations.settle;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final double t = _c.value;
        if (!_c.isAnimating) return child!;
        if (reduce) return Opacity(opacity: 1 - 0.4 * math.sin(t * math.pi), child: child);
        // Up fast (first third), then settle back with a little give.
        final double s = t < 0.3
            ? 1 + 0.07 * Curves.easeOut.transform(t / 0.3)
            : 1 + 0.07 * (1 - PlixEasing.settle.transform((t - 0.3) / 0.7));
        return Transform.scale(scale: s, child: child);
      },
    );
  }
}
