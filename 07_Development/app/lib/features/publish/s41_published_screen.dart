import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_slot_art.dart';
import '../library/widgets/document_page_image.dart';
import 'earned_icon_peel.dart';

/// S41 · Published: a sheet that says where the resource is (live or in review), never both the same.
class S41PublishedScreen extends StatefulWidget {
  const S41PublishedScreen({super.key, required this.session, required this.resourceId});

  final AppSession session;

  /// The published document's id.
  final String resourceId;

  @override
  State<S41PublishedScreen> createState() => _S41PublishedScreenState();
}

class _S41PublishedScreenState extends State<S41PublishedScreen> {
  PlixDocument? get _doc {
    for (final d in widget.session.documents) {
      if (d.id == widget.resourceId) return d;
    }
    return null;
  }

  /// The earned-icon moment (first live publish) or the tier 2 toast (every later one), over the sheet.
  OverlayEntry? _over;
  Timer? _toastTimer;
  late final bool _first = _doc?.status == 'live' &&
      !widget.session.peekMomentSeen &&
      widget.session.documents.where((d) => d.status == 'live').length == 1;
  late bool _peeling = _first;

  @override
  void initState() {
    super.initState();
    if (_doc?.status != 'live') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _first ? _playPeek() : _toast();
    });
  }

  void _playPeek() {
    widget.session.setPeekMomentSeen();
    _show(EarnedIconPeel(
      name: 'Peek',
      reason: 'Your first resource is live',
      asset: 'assets/images/app_icons/v3-tag/svg/01-peek-composite.svg',
      onLeaving: () => setState(() => _peeling = false),
      onDone: _hide,
    ));
  }

  void _toast() {
    PlixCelebrationToast.landed();
    final leave = ValueNotifier(false);
    _show(_ToastSlot(leave: leave, onTap: () => leave.value = true, onGone: _hide));
    _toastTimer = Timer(PlixDurations.snackbarAction, () => leave.value = true); // celebration-toast.duration, 6 s
  }

  void _show(Widget child) => Overlay.of(context, rootOverlay: true).insert(_over = OverlayEntry(builder: (_) => child));

  void _hide() {
    _toastTimer?.cancel();
    _over?.remove();
    _over = null;
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final s = widget.session;
    final doc = _doc;
    final live = doc?.status == 'live';
    final title = !live
        ? 'Sent for review'
        : _first
            ? 'It’s live. Share it.'
        : doc!.title.length <= 24
            ? 'Your ${doc.title} are live'
            : 'Your notes are live';
    final sheet = PlixSheetFrame(
      foot: [
        PlixSheetButton(label: 'Done', onTap: () => context.go(R.s10)),
        const SizedBox(height: PlixSpace.s3),
        TextButton(
          onPressed: () => context.go(R.s60),
          child: const Text('My publications'),
        ),
      ],
      children: [
        Center(
          child: live
              ? PlixSlotArt.me('s41-live-slot', s, width: PlixSpace.s14 + PlixSpace.s12)
              : const PlixArt('s41-in-review', width: PlixSpace.s14 + PlixSpace.s12, height: PlixSpace.s14 + PlixSpace.s7),
        ),
        const SizedBox(height: PlixSpace.s5),
        Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: PlixType.headlineSmall.copyWith(color: px.ink))),
        const SizedBox(height: PlixSpace.s3),
        Text(
          live ? 'Share the link with your class.' : 'Usually within 24 h. We’ll tell you when it’s live.',
          textAlign: TextAlign.center,
          style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
        ),
        if (doc != null)
          Container(
            margin: const EdgeInsets.only(top: PlixSpace.s6),
            padding: const EdgeInsets.all(PlixSpace.s5),
            decoration: BoxDecoration(
              color: px.surface,
              borderRadius: BorderRadius.circular(PlixRadius.card),
              border: Border.all(color: px.line),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                  child: Container(
                    width: PlixSpace.s13,
                    height: PlixSpace.s13 * PlixC.cardThumbnailRatio,
                    foregroundDecoration: BoxDecoration(border: Border.all(color: px.line), borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
                    child: DocumentPageImage(docId: doc.id, page: 0),
                  ),
                ),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                      Text(
                        '${doc.mb} MB · ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}',
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                      ),
                      Wrap(
                        spacing: PlixSpace.s4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PlixStatus(kind: live ? PlixStatusKind.live : PlixStatusKind.review),
                          if (s.tagHandle != null)
                            PlixTagChip(emoji: s.tagEmoji ?? '', handle: s.tagHandle!, color: PlixTagColors.byId(s.tagColour ?? 'butter')),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: PlixSpace.s4),
        Row(
          children: [
            Icon(PlixIcons.info, size: PlixIcon.sm, color: px.inkMuted),
            const SizedBox(width: PlixSpace.s3),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: PlixSpace.s2,
                children: [
                  Text('You earn a point when 5 people open it.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                  TextButton(
                    onPressed: () => context.go(R.s51),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, textStyle: PlixType.labelMedium),
                    child: const Text('How points work'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
    // the sheet waits below until the moment is over
    final motion = PlixMotion.of(PlixMotion.sheetEnter, reduce: MediaQuery.disableAnimationsOf(context));
    return AnimatedSlide(
      offset: Offset(0, _peeling ? 1 : 0),
      duration: motion.duration,
      curve: motion.curve,
      child: ExcludeSemantics(excluding: _peeling, child: sheet),
    );
  }
}

/// T2: the Orchid toast drops in at the top, once, and never blocks the sheet under it. One tap sends it away.
class _ToastSlot extends StatefulWidget {
  const _ToastSlot({required this.leave, required this.onTap, required this.onGone});

  final ValueNotifier<bool> leave;
  final VoidCallback onTap, onGone;

  @override
  State<_ToastSlot> createState() => _ToastSlotState();
}

class _ToastSlotState extends State<_ToastSlot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: PlixMotion.snackbarEnter.duration,
    reverseDuration: PlixMotion.snackbarExit.duration,
  );
  bool _started = false;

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
    await _c.reverse().orCancel.catchError((_) {});
    if (mounted) widget.onGone();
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
          child: PlixCelebrationToast(message: 'It’s live. Share it.', art: const PlixArt('s41-live-slot'), onDismiss: widget.onTap),
        ),
      ),
    );
  }
}
