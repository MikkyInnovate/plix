import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_slot_art.dart';

/// T3 · "Helped 5 students": the student's own Tag, one line, one tap anywhere dismisses. Nothing opens it yet: the app
/// doesn't hear about the 5th open.
class T3HelpedMomentDialog extends StatelessWidget {
  const T3HelpedMomentDialog({super.key, required this.session, required this.course});

  final AppSession session;
  final String course;

  static Future<void> show(BuildContext context, {required AppSession session, required String course}) {
    plixHaptic(PlixHaptics.celebrationLand);
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => T3HelpedMomentDialog(session: session, course: course),
    );
  }

  /// A long title is cut at a word, so the line stays a moment.
  static String short(String t, [int n = 36]) => t.length > n ? '${t.substring(0, t.lastIndexOf(' ', n).clamp(1, n))}…' : t;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Dialog(
        insetPadding: const EdgeInsets.all(PlixSpace.insetScreen),
        backgroundColor: px.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.moment)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(PlixSpace.s7, PlixSpace.s8, PlixSpace.s7, PlixSpace.s7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(builder: (context, c) {
                final double w = c.maxWidth < PlixCelebrations.big.artSize ? c.maxWidth : PlixCelebrations.big.artSize;
                return Center(child: PlixSlotArt.me('t3-helped-slot', session, width: w));
              }),
              const SizedBox(height: PlixSpace.s5),
              Semantics(
                header: true,
                child: Text(
                  'Your ${short(course)} notes just helped 5 students 🎉',
                  textAlign: TextAlign.center,
                  style: PlixType.headlineMedium.copyWith(color: px.ink),
                ),
              ),
              const SizedBox(height: PlixSpace.s5),
              Text('5 people opened them. That’s a point.', textAlign: TextAlign.center, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
              const SizedBox(height: PlixSpace.s5),
              PlixSheetButton(label: 'Done', onTap: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

/// T4 · "Top 10 this month": full screen. Only numbers the app has: it doesn't know this month's rank, so none is shown.
class T4Top10Screen extends StatelessWidget {
  const T4Top10Screen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final handle = session.tagHandle;
    final long = (handle?.length ?? 0) > 14;
    final fact = PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular);
    void close() => context.canPop() ? context.pop() : context.go('/');
    return Scaffold(
      backgroundColor: px.background,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(PlixSpace.s8, PlixSpace.s10, PlixSpace.s8, PlixSpace.s12),
                child: Column(
                  children: [
                    LayoutBuilder(builder: (context, c) {
                      final double w = c.maxWidth < PlixCelebrations.huge.artSize ? c.maxWidth : PlixCelebrations.huge.artSize;
                      return PlixSlotArt.me('t4-rank-hero', session, width: w);
                    }),
                    SizedBox(height: long ? PlixSpace.s4 : PlixSpace.s6),
                    Semantics(
                      header: true,
                      child: Text(
                        'You’re in this month’s top 10. Thank\u00A0you${handle == null ? '' : ', $handle'}.',
                        textAlign: TextAlign.center,
                        style: (long ? PlixType.headlineSmall : PlixType.displaySmall).copyWith(color: px.ink),
                      ),
                    ),
                    const SizedBox(height: PlixSpace.s6),
                    Text(
                      'Your notes helped people when it mattered.',
                      textAlign: TextAlign.center,
                      style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                    ),
                    const SizedBox(height: PlixSpace.s6),
                    Wrap(
                      spacing: PlixSpace.s6,
                      runSpacing: PlixSpace.s2,
                      alignment: WrapAlignment.center,
                      children: [
                        Text('Helped ${PlixFormat.countNoun(session.helpedCount, 'student', 'students')}', style: fact),
                        Text(PlixFormat.countNoun(session.points, 'pt', 'pts'), style: fact),
                      ],
                    ),
                    const SizedBox(height: PlixSpace.s6),
                    SizedBox(width: PlixSpace.s14 * 4, child: PlixSheetButton(label: 'Done', onTap: close)),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: PlixSpace.s4,
              end: PlixSpace.s4,
              child: IconButton(tooltip: 'Close', onPressed: close, icon: Icon(PlixIcons.close, color: px.ink)),
            ),
          ],
        ),
      ),
    );
  }
}
