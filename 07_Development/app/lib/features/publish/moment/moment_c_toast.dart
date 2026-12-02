import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/plix_state.dart';
import 'publish_moment_kit.dart';

/// Look C · Toast on the document. No sheet at all: S40 closes onto the document (S12), its Live chip arrives in the
/// header, the tier 2 celebration toast drops in once ("It’s live. 5 opens earns a point." · Share), and the header
/// offers Share and Send to a handle while you're on it. The fastest and least in the way.
///
/// First publish: the Peek moment instead of the toast (celebration.md: the icon moment replaces tier 2).
/// In review: no celebration, just the snackbar that says where it is.
void showPublishToast({required NavigatorState nav, required GoRouter router, required AppSession session, required PublishLanding landing}) {
  final ctx = nav.context;
  if (!landing.live) {
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger != null) showPlixSnackOn(messenger, 'Sent for review. Usually within 24 h.');
    announcePublished(ctx, live: false);
    return;
  }
  announcePublished(ctx, live: true);
  if (landing.first) {
    showPeekMoment(nav.overlay!, session);
    return;
  }
  PlixCelebrationToast.landed();
  final leave = ValueNotifier(false);
  late final OverlayEntry entry;
  final timer = Timer(PlixDurations.snackbarAction, () => leave.value = true); // celebration-toast.duration, 6 s
  entry = OverlayEntry(
    builder: (_) => _ToastSlot(
      leave: leave,
      session: session,
      landing: landing,
      router: router,
      onGone: () {
        timer.cancel();
        if (entry.mounted) entry.remove();
      },
    ),
  );
  nav.overlay!.insert(entry);
}

class _ToastSlot extends StatefulWidget {
  const _ToastSlot({required this.leave, required this.session, required this.landing, required this.router, required this.onGone});

  final ValueNotifier<bool> leave;
  final AppSession session;
  final PublishLanding landing;
  final GoRouter router;
  final VoidCallback onGone;

  @override
  State<_ToastSlot> createState() => _ToastSlotState();
}

class _ToastSlotState extends State<_ToastSlot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: PlixMotion.snackbarEnter.duration,
    reverseDuration: PlixMotion.snackbarExit.duration,
  );
  bool _started = false, _gone = false;

  @override
  void initState() {
    super.initState();
    widget.leave.addListener(_leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) _c.duration = _c.reverseDuration = PlixMotion.reduced.duration;
    _c.forward();
  }

  Future<void> _leave() async {
    if (_gone) return;
    await _c.reverse().orCancel.catchError((_) {});
    if (_gone) return;
    _gone = true;
    widget.onGone();
  }

  @override
  void dispose() {
    widget.leave.removeListener(_leave);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Positioned(
      top: MediaQuery.viewPaddingOf(context).top + PlixSpace.s3,
      left: PlixSpace.s4,
      right: PlixSpace.s4,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final v = PlixMotion.snackbarEnter.curve.transform(_c.value);
          return Opacity(opacity: _c.value, child: Transform.translate(offset: Offset(0, reduce ? 0 : -PlixSpace.s5 * (1 - v)), child: child));
        },
        child: Material(
          type: MaterialType.transparency,
          child: GestureDetector(
            onLongPress: () {
              _gone = true;
              replayPublishMoment(context, session: widget.session, landing: widget.landing, close: widget.onGone);
            },
            // Said once by the announcement; the toast itself stays quiet so it isn't read twice. Its Share is also in
            // the document header, where a screen reader can reach it.
            child: ExcludeSemantics(
              child: Builder(
                builder: (toast) => PlixCelebrationToast(
                  message: 'It’s live. 5 opens earns a point.',
                  art: const PlixArt('s41-live-slot'),
                  actionLabel: 'Share',
                  onAction: () {
                    widget.leave.value = true;
                    sharePublished(toast, widget.session, widget.landing.docId, router: widget.router);
                  },
                  onDismiss: () => widget.leave.value = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final Set<String> _chipPlayed = {};

/// A replay asks the chip to arrive again.
void replayLiveChip(String docId) => _chipPlayed.remove(docId);

/// S12 hook: the status chip of the document that has just gone live in look C arrives instead of popping in. It grows
/// from its start edge on the `container` curve with a `highlight-new` wash behind it that fades (UI chrome never
/// bounces). Anything else: the chip as it is.
class PublishLiveIn extends StatefulWidget {
  const PublishLiveIn({super.key, required this.docId, required this.child});

  final String docId;
  final Widget child;

  @override
  State<PublishLiveIn> createState() => _PublishLiveInState();
}

class _PublishLiveInState extends State<PublishLiveIn> {
  int _plays = 0;

  @override
  void initState() {
    super.initState();
    publishJustLanded.addListener(_heard);
    if (_due()) _plays++;
  }

  bool _due() {
    if (publishJustLanded.value != widget.docId || _chipPlayed.contains(widget.docId)) return false;
    _chipPlayed.add(widget.docId);
    return true;
  }

  void _heard() {
    if (_due()) setState(() => _plays++);
  }

  @override
  void dispose() {
    publishJustLanded.removeListener(_heard);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _plays == 0 ? widget.child : _Arrive(key: ValueKey(_plays), child: widget.child);
}

class _Arrive extends StatefulWidget {
  const _Arrive({super.key, required this.child});

  final Widget child;

  @override
  State<_Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<_Arrive> with SingleTickerProviderStateMixin {
  // waits for the sheet to leave (200 ms), grows in 500 ms, the wash fades by 1.9 s
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final ms = _c.value * 1900;
        final grow = phase(ms, 200, 700, PlixMotion.container.curve);
        final wash = 1 - phase(ms, 700, 1900, PlixMotion.highlight.curve);
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: grow,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: px.highlightNew.withValues(alpha: wash * (grow > 0 ? 1 : 0)),
                borderRadius: BorderRadius.circular(PlixC.statusRadius),
                boxShadow: [BoxShadow(color: px.highlightNew.withValues(alpha: wash), spreadRadius: PlixSpace.s2)],
              ),
              child: Opacity(opacity: phase(ms, 260, 600), child: child),
            ),
          ),
        );
      },
    );
  }
}

/// S12 hook: under the header, while this run of the app has just published the document in look C, Share and Send
/// to a handle sit right there. Long-press it in a test build to try the next look.
class PublishShareRow extends StatelessWidget {
  const PublishShareRow({super.key, required this.session, required this.doc});

  final AppSession session;
  final PlixDocument doc;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: publishJustLanded,
        builder: (context, landed, _) {
          final on = landed == doc.id && doc.status == 'live';
          final reduce = MediaQuery.disableAnimationsOf(context);
          return AnimatedSize(
            duration: PlixMotion.of(PlixMotion.container, reduce: reduce).duration,
            curve: PlixMotion.container.curve,
            alignment: Alignment.topCenter,
            child: !on ? const SizedBox(width: double.infinity) : _Row(session: session, doc: doc),
          );
        },
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.session, required this.doc});

  final AppSession session;
  final PlixDocument doc;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    final landing = PublishLanding(docId: doc.id, live: true, first: false);
    return GestureDetector(
      onLongPress: () => replayPublishMoment(context, session: session, landing: landing, close: () {}),
      child: Padding(
        padding: const EdgeInsets.only(top: PlixSpace.s5),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Builder(
                builder: (button) => PlixQuietButton(
                  label: publishShareLabel,
                  icon: PlixIcons.share,
                  expand: true,
                  height: PlixSpace.touchTarget,
                  onTap: () => sharePublished(button, session, doc.id, router: router),
                ),
              ),
            ),
            const SizedBox(width: PlixSpace.s4),
            Expanded(
              flex: 3,
              child: PlixQuietButton(
                label: 'Send to a handle',
                icon: PlixIcons.send,
                expand: true,
                height: PlixSpace.touchTarget,
                onTap: () => sendPublished(router, doc.id),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
