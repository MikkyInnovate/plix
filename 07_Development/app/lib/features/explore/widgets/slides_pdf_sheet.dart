import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/local_notify.dart';
import '../../../core/services/slides_pdf.dart';
import '../../../core/services/activity_log.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/sheet_page.dart';
import '../../../ui/download_logo.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/plix_state.dart';

/// The action's icon and words, the same at every entry point (S32's video stage, the playlist's ⋮).
const IconData slidesPdfIcon = PhosphorIconsRegular.filePdf;
const String slidesPdfLabel = 'Make slides PDF';

/// "Make slides PDF" on a library video ([SlidesPdf]): a sheet with the Plix logo filling as the video is scanned,
/// "Found 12 slides · 18:40 of 52:10" and Cancel. When it's saved the sheet closes and a snackbar offers Open (S12).
/// A video with no slide changes says so plainly. Closing the sheet any way cancels.
Future<void> showSlidesPdfSheet(
  BuildContext context, {
  required AppSession session,
  required PlixResource video,
  double? snackAbove,
  @visibleForTesting SlidesPdf Function()? job,
}) {
  // taken from the screen, not the sheet: the job can finish after the sheet has closed
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  return showPlixSheet<void>(
    context,
    builder: (_) => _SlidesPdfSheet(session: session, video: video, messenger: messenger, router: router, snackAbove: snackAbove, job: job ?? SlidesPdf.new),
  );
}

enum _Phase { working, noSlides, failed, saveFailed }

class _SlidesPdfSheet extends StatefulWidget {
  const _SlidesPdfSheet({
    required this.session,
    required this.video,
    required this.messenger,
    required this.router,
    required this.job,
    this.snackAbove,
  });

  final AppSession session;
  final PlixResource video;
  final ScaffoldMessengerState messenger;
  final GoRouter router;
  final SlidesPdf Function() job;
  final double? snackAbove;

  @override
  State<_SlidesPdfSheet> createState() => _SlidesPdfSheetState();
}

class _SlidesPdfSheetState extends State<_SlidesPdfSheet> {
  SlidesPdf? _job;
  SlidesProgress? _progress;
  _Phase _phase = _Phase.working;
  bool _diskFull = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _job?.cancel(); // swiped away or Cancel: stop scanning, drop the frames
    _job = null;
    super.dispose();
  }

  Future<void> _start() async {
    // a long scan may finish after the student leaves the app: ask now (once) so the iPhone can say when it's ready
    LocalNotify.ensurePermission();
    final job = widget.job();
    setState(() {
      _job = job;
      _progress = null;
      _phase = _Phase.working;
    });
    final result = await job.make(widget.video, onProgress: (p) {
      if (mounted && identical(_job, job)) setState(() => _progress = p);
    });
    if (!identical(_job, job) && result.status != SlidesPdfStatus.saved) return;
    switch (result.status) {
      case SlidesPdfStatus.saved:
        _job = null;
        final doc = result.document!;
        widget.session.addDocument(doc); // even if the sheet was closed while the PDF was being written
        ActivityLog.add(ActivityKind.slidesPdf, 'Made a slides PDF: ${doc.title}', target: doc.id, route: '/library/doc/${doc.id}');
        final note = result.truncatedByLength
            ? ' from the first 3 hours'
            : result.truncatedByCount
                ? ' (first ${SlidesPdf.maxSlides} slides)'
                : '';
        if (mounted) Navigator.of(context).pop();
        LocalNotify.showIfBackground('Slides PDF ready', '${doc.title} is in your Library$note.');
        showPlixSnackOn(
          widget.messenger,
          'Slides PDF saved$note',
          action: 'Open',
          onAction: () => widget.router.push('/library/doc/${doc.id}'),
          above: widget.snackAbove,
        );
      case SlidesPdfStatus.cancelled:
        _job = null;
        if (mounted) Navigator.of(context).maybePop();
      case SlidesPdfStatus.noSlides:
        _job = null;
        if (mounted) setState(() => _phase = _Phase.noSlides);
      case SlidesPdfStatus.failed:
        _job = null;
        if (mounted) setState(() => _phase = _Phase.failed);
      case SlidesPdfStatus.saveFailed:
        _job = null;
        if (mounted) {
          setState(() {
            _phase = _Phase.saveFailed;
            _diskFull = result.diskFull;
          });
        }
    }
  }

  void _cancel() {
    final job = _job;
    _job = null;
    job?.cancel();
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final head = PlixType.headlineSmall.copyWith(color: px.ink);
    final body = PlixType.bodyMedium.copyWith(color: px.inkMuted);
    Widget title(String t) => Semantics(header: true, child: Text(t, style: head));

    switch (_phase) {
      case _Phase.working:
        final p = _progress;
        final line = p == null || p.durationSec <= 0
            ? 'Opening the video…'
            : 'Found ${PlixFormat.countNoun(p.found, 'slide', 'slides')} · ${SlidesPdf.clock(p.positionSec)} of ${SlidesPdf.clock(p.durationSec)}';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: PlixSpace.s4),
            title('Making slides PDF'),
            const SizedBox(height: PlixSpace.s7),
            Center(child: DownloadLogo(progress: p?.fraction ?? 0)),
            const SizedBox(height: PlixSpace.s6),
            Semantics(
              liveRegion: true,
              child: Text(line,
                  textAlign: TextAlign.center,
                  style: PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
            ),
            const SizedBox(height: PlixSpace.s2),
            Text('Each slide becomes a page. Keep Plix open while it looks.', textAlign: TextAlign.center, style: body),
            const SizedBox(height: PlixSpace.s7),
            PlixQuietButton(expand: true, label: 'Cancel', onTap: _cancel),
          ],
        );
      case _Phase.noSlides:
        return _Message(
          title: title('This video doesn’t seem to have slides.'),
          body: Text(
            'Plix keeps a picture each time the screen changes to something new and holds still, like a slide. '
            'This video never settled on a new picture, so there’s nothing to save.',
            style: body,
          ),
          actions: [PlixQuietButton(dark: true, expand: true, label: 'Done', onTap: () => Navigator.of(context).maybePop())],
        );
      case _Phase.failed:
        return _Message(
          title: title('We couldn’t read this video'),
          body: Text('Check your connection, then try again.', style: body),
          actions: [
            PlixQuietButton(dark: true, expand: true, icon: PlixIcons.refresh, label: 'Try again', onTap: _start),
            const SizedBox(height: PlixSpace.s3),
            PlixQuietButton(expand: true, label: 'Close', onTap: () => Navigator.of(context).maybePop()),
          ],
        );
      case _Phase.saveFailed:
        return _Message(
          title: title('The slides PDF didn’t save'),
          body: Text(
            _diskFull ? 'Your phone is full. Free up space, then try again.' : 'Something went wrong writing the PDF. Try again.',
            style: body,
          ),
          actions: [
            PlixQuietButton(dark: true, expand: true, icon: PlixIcons.refresh, label: 'Try again', onTap: _start),
            const SizedBox(height: PlixSpace.s3),
            PlixQuietButton(expand: true, label: 'Close', onTap: () => Navigator.of(context).maybePop()),
          ],
        );
    }
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, required this.actions});

  final Widget title;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PlixSpace.s4),
          title,
          const SizedBox(height: PlixSpace.s3),
          body,
          const SizedBox(height: PlixSpace.s7),
          ...actions,
        ],
      );
}
