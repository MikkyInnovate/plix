import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/material_download_service.dart';
import '../../core/services/open_tracker.dart';
import '../../core/services/resource_file_type.dart';
import '../../core/services/slides_pdf.dart';
import '../../core/services/video_playback.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_scale.dart';
import '../../ui/share_origin.dart';
import '../../ui/uploader_avatar.dart';
import '../guide/guide_progress.dart';
import '../library/widgets/library_menu.dart';
import '../../ui/unfold.dart';
import 'widgets/plix_material_card.dart';
import 'widgets/plix_video_frame.dart';
import 'widgets/preview_page_switcher.dart';
import 'widgets/resource_page_image.dart';
import 'widgets/slides_pdf_sheet.dart';
import 'widgets/switcher/switcher_deck.dart';
import 'widgets/switcher/switcher_kit.dart';

/// S32 · Resource, A · Viewer (Mikky n072, details cut to one line n081): the pages first, then the title, the Tag and
/// one line of facts; Bookmark and Download in their own row under the list.
const bool _shareLinkLive = bool.fromEnvironment('SHARE_LINK_LIVE');

class S32ResourceScreen extends StatefulWidget {
  const S32ResourceScreen({super.key, required this.session, required this.resourceId});

  final AppSession session;
  final String resourceId;

  @override
  State<S32ResourceScreen> createState() => _S32ResourceScreenState();
}

enum _Missing { gone, offline }

class _S32ResourceScreenState extends State<S32ResourceScreen> {
  // Snackbars float above the pinned Bookmark · Download row, never on it (Mikky, 2026-11-30).
  final GlobalKey _dockKey = GlobalKey();
  double? get _dockHeight => (_dockKey.currentContext?.findRenderObject() as RenderBox?)?.size.height;

  /// The preview shows the first 3 pages (FR-EXP-04); the rest come with the download.
  static const int _cap = 3;

  PageController? _pages;
  double _fraction = 0;
  final ValueNotifier<int> _current = ValueNotifier(0);
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _titled = ValueNotifier(false);

  /// Bumped when a page past the preview is asked for: Download swells once.
  final ValueNotifier<int> _downloadNudge = ValueNotifier(0);
  double _infoHeight = 160;

  PlixResource? _liveResource;
  _Missing? _missing;
  bool _downloading = false;
  double _downloadProgress = 0.0;
  int? _stoppedAt;
  File? _cachedFile;

  @override
  void initState() {
    super.initState();
    restorePreviewSwitcherLook();
    GuideProgress.instance.markDone(GuideStep.open); // the guide's "Open a note"
    _fetchLiveResource();
    _checkCachedFile();
    ResourcePreviewPdf.kindOf(widget.resourceId).addListener(_kindKnown);
    _scroll.addListener(() => _titled.value = _scroll.hasClients && _scroll.offset > _titleGone);
  }

  double _stageHeight = 0;
  double get _titleGone => _stageHeight + PlixSpace.s12;

  /// The file's real type is known (from the preview's bytes): a file that isn't a PDF previews one page.
  void _kindKnown() {
    if (!mounted) return;
    final res = _findResource();
    if (res != null && _current.value >= _shown(res)) _current.value = 0;
    setState(() {});
  }

  ResourceFileKind? get _kind => ResourcePreviewPdf.kindOf(widget.resourceId).value;

  @override
  void dispose() {
    ResourcePreviewPdf.kindOf(widget.resourceId).removeListener(_kindKnown);
    _pages?.dispose();
    _scroll.dispose();
    _current.dispose();
    _titled.dispose();
    _downloadNudge.dispose();
    super.dispose();
  }

  Future<void> _checkCachedFile() async {
    try {
      final cached = await MaterialDownloadService.getCachedFile(widget.resourceId);
      if (cached != null && mounted) setState(() => _cachedFile = cached);
    } catch (_) {}
  }

  Future<void> _download(PlixResource res) async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0.0;
      _stoppedAt = null;
    });
    try {
      final file = await MaterialDownloadService.downloadMaterial(
        res.id,
        onProgress: (p) {
          // one rebuild per whole percent, not one per 64 KB chunk
          final v = p.clamp(0.0, 1.0);
          if (mounted && (v * 100).floor() != (_downloadProgress * 100).floor()) setState(() => _downloadProgress = v);
        },
      );
      if (file != null) {
        OpenTracker.recordOpen(res.id, title: res.title); // counts towards the publisher's helped and point; never blocks
        widget.session.toggleDownloadResource(res, localPath: file.path);
        if (mounted) {
          setState(() => _cachedFile = file);
          showPlixSnack(context, 'Downloaded. It’s ready offline.', above: _dockHeight);
        }
      }
    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) setState(() => _stoppedAt = (_downloadProgress * 100).round());
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  /// Opens the reader. On iPhone a downloaded Word / PowerPoint / Excel file goes straight to Apple's QuickLook (native
  /// rendering, full screen); everything else goes to S33, which sorts non-PDFs out itself.
  Future<void> _open(PlixResource res) async {
    if (res.isVideo) return _play(res);
    final kind = _kind, file = _cachedFile;
    if (kind != null && file != null && QuickLook.available && kind.quickLookable && !kind.isPdf && !kind.isImage) {
      OpenTracker.recordOpen(res.id, title: res.title); // as S33 does on every open; never blocks
      final typed = await ResourceFileType.typedCopy(file, kind, name: res.title);
      if (await QuickLook.open(typed.path)) return;
    }
    if (mounted) context.push('/viewer/resource/${res.id}');
  }

  bool _starting = false;

  /// A video plays full screen with the platform's controls (iPhone: AVPlayer, streamed unless downloaded; Android: the
  /// system player). Counted as an open, like a document.
  Future<void> _play(PlixResource res) async {
    if (_starting) return;
    _starting = true;
    plixHaptic(PlixHaptics.reorderSlot);
    final bool ok;
    try {
      ok = await VideoPlayback.play(res, downloaded: _cachedFile);
    } finally {
      _starting = false; // a throw must not leave Play dead on this screen
    }
    if (!ok && mounted) showPlixSnack(context, 'This video didn’t play. Check your connection, then try again.', above: _dockHeight);
  }

  /// To page [i] of the preview (the switcher, the edge buttons): a slide, or a cut when motion is reduced.
  void _goTo(int i) {
    final pages = _pages;
    if (pages == null || !pages.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(i);
    } else {
      pages.animateToPage(i, duration: PlixMotion.tabSwitch.duration, curve: PlixMotion.tabSwitch.curve);
    }
  }

  void _toggleBookmark(PlixResource res) {
    final was = widget.session.savedResources.any((r) => r.id == res.id);
    widget.session.toggleSaveResource(res);
    setState(() {});
    if (!was) showPlixSnack(context, 'Bookmarked. Find it in Library.', action: 'View', onAction: () => context.go(R.s14), above: _dockHeight);
  }

  void _signInOr(SignInReason reason, String route) =>
      context.push(widget.session.signedIn ? route : '${R.s05}?reason=${reason.name}');

  Future<void> _fetchLiveResource() async {
    var answered = false;
    for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources]) {
      if (r.id == widget.resourceId) {
        setState(() => _liveResource = r);
        return;
      }
    }
    try {
      final res = await SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, level, page_count, size_bytes, pdf_path')
          .eq('id', widget.resourceId)
          .maybeSingle();
      answered = true;
      if (res != null && mounted) {
        final m = res;
        final sizeBytes = m['size_bytes'] as int? ?? 1048576;
        final title = m['title'] as String? ?? 'Study Material';
        final rawCourse = m['course_code_display'] as String? ?? '';
        final courseCode = rawCourse.isNotEmpty
            ? rawCourse
            : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(title)?.group(1)?.toUpperCase() ?? '');
        setState(() {
          _liveResource = PlixResource(
            id: m['id'] as String? ?? widget.resourceId,
            title: title,
            type: m['type'] as String? ?? 'lecture_notes',
            university: widget.session.chosenUniversity,
            mb: double.parse((sizeBytes / (1024 * 1024)).toStringAsFixed(2)),
            pages: m['page_count'] as int? ?? 1,
            by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            courseCode: courseCode,
            level: m['level'] as String? ?? '',
            status: 'live',
            filePath: m['pdf_path'] as String? ?? '',
          );
        });
        return;
      }
    } catch (e) {
      debugPrint('Error fetching resource from Supabase: $e');
    }

    // Try Supabase RPC get_resource_url for metadata
    try {
      final info = await MaterialDownloadService.getDownloadInfo(widget.resourceId);
      if (info != null && mounted) {
        final sizeBytes = info['size_bytes'] as int? ?? 1048576;
        final title = info['title'] as String? ?? 'Study Material';
        final rawCourse = RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(title)?.group(1) ?? '';
        setState(() {
          _liveResource = PlixResource(
            id: widget.resourceId,
            title: title,
            type: info['type'] as String? ?? 'lecture_notes',
            university: widget.session.chosenUniversity,
            mb: double.parse((sizeBytes / (1024 * 1024)).toStringAsFixed(2)),
            pages: info['page_count'] as int? ?? 1,
            by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            courseCode: rawCourse.toUpperCase(),
            level: '', // not in this answer
            status: 'live',
            filePath: info['pdf_path'] as String? ?? '',
          );
        });
      }
    } catch (_) {}
    if (mounted && _liveResource == null) setState(() => _missing = answered ? _Missing.gone : _Missing.offline);
  }

  PlixResource? _findResource() {
    if (_liveResource != null) return _liveResource;
    // Check in session saved or downloaded
    for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources]) {
      if (r.id == widget.resourceId) return r;
    }
    return null;
  }

  void _tapPage(int i, PlixResource res) {
    if (i == _current.value && i < _shown(res)) {
      _open(res);
      return;
    }
    _goTo(i);
  }

  /// Pages in the preview: up to 3 of a PDF; one face of anything else (QuickLook and images give the first page only).
  int _shown(PlixResource r) {
    final k = _kind;
    if (k != null && !k.isPdf) return 1;
    return math.min(_cap, math.max(1, r.pages));
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final res = _findResource();
    return Scaffold(
      backgroundColor: px.background,
      appBar: _bar(context, res),
      body: res == null
          ? switch (_missing) {
              null => const _S32Skeleton(),
              _Missing.gone => PlixState(
                  art: 's32-unavailable',
                  headline: 'This resource is no longer available.',
                  actions: [PlixQuietButton(icon: PlixIcons.navExplore, label: 'Explore', onTap: () => context.go(R.s30))],
                ),
              _Missing.offline => PlixState(
                  headline: 'Check your connection, then try again.',
                  actions: [
                    PlixQuietButton(
                      icon: PlixIcons.refresh,
                      label: 'Retry',
                      onTap: () {
                        setState(() => _missing = null);
                        _fetchLiveResource();
                      },
                    ),
                  ],
                ),
            }
          : Column(
              children: [
                Expanded(child: _viewer(context, res)),
                _dock(context, res),
              ],
            ),
    );
  }

  PreferredSizeWidget _bar(BuildContext context, PlixResource? res) {
    final px = PlixTheme.of(context);
    return AppBar(
      toolbarHeight: PlixC.appBarHeight,
      backgroundColor: px.background,
      leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
      titleSpacing: PlixC.appBarTitleGap,
      title: res == null
          ? null
          : ValueListenableBuilder<bool>(
              valueListenable: _titled,
              builder: (context, on, child) => AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: PlixMotion.stateChange.duration,
                curve: PlixMotion.stateChange.curve,
                child: child,
              ),
              child: ExcludeSemantics(
                child: Text(res.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.headlineSmall.copyWith(color: px.ink)),
              ),
            ),
      actions: res == null
          ? null
          : [
              // The share button's own context: iOS draws the share sheet from it (sharePositionOrigin).
              // the app's own menu everywhere (Mikky, 2026-12-01: these two "dropdown style and interaction is off")
              Builder(
                builder: (shareButton) => LibraryMenuButton(
                  tooltip: 'Share',
                  icon: PlixIcons.share,
                  color: px.ink,
                  items: () => [
                    // Hidden until the share page is live (Mikky 2026-11-30).
                    if (_shareLinkLive)
                      LibraryMenuEntry(
                        label: 'Share link',
                        icon: PhosphorIconsRegular.link,
                        onSelected: () => Share.share(
                          'https://useplix.app/r/${res.id}',
                          subject: res.title,
                          sharePositionOrigin: shareOrigin(shareButton),
                        ),
                      ),
                    LibraryMenuEntry(
                      label: 'Send to a handle',
                      icon: PlixIcons.send,
                      onSelected: () => _signInOr(SignInReason.send, '${R.s42}?resource=${res.id}'),
                    ),
                  ],
                ),
              ),
              LibraryMenuButton(
                tooltip: 'More',
                color: px.ink,
                items: () => [
                  LibraryMenuEntry(
                    label: 'Report',
                    icon: PhosphorIconsRegular.flag,
                    onSelected: () => _signInOr(SignInReason.report, '/report/${res.id}'),
                  ),
                ],
              ),
              const SizedBox(width: PlixC.appBarPaddingX),
            ],
    );
  }

  Widget _viewer(BuildContext context, PlixResource res) => res.isVideo
      ? _videoStage(context, res)
      : ValueListenableBuilder<PreviewSwitcherLook>(valueListenable: previewSwitcherLook, builder: (context, look, _) => _stage(context, res, look));

  Widget _stage(BuildContext context, PlixResource res, PreviewSwitcherLook look) {
    final px = PlixTheme.of(context);
    final shown = _shown(res);
    final more = res.pages - shown;
    final sizeBytes = (res.mb * 1024 * 1024).round();
    // The page switcher on trial (switcher_kit.dart): A is the deck on the stage itself, B and C sit under the pages.
    final model = SwitcherModel(
      shown: shown,
      total: math.max(shown, res.pages),
      current: _current,
      thumb: (context, i) => ResourcePageImage(resourceId: res.id, page: i, sizeBytes: sizeBytes, downloaded: _cachedFile, compact: true),
      onPick: (i) => i == _current.value && i < shown ? _open(res) : _goTo(i),
      onShow: _goTo,
      onLocked: (_) => _downloadNudge.value++,
    );
    return LayoutBuilder(builder: (context, box) {
      const double base = PlixSpace.s14 * 3, tall = PlixC.cardThumbnailRatio;
      final double footHeight = look.footHeight; // the page switcher
      const double pad = PlixSpace.s6 + PlixSpace.s5;
      // No dead space above the pinned row (n089): the pages grow into what is left; a neighbour always peeks.
      final double room = box.maxHeight - _infoHeight - PlixSpace.s2 - PlixSpace.s6;
      final double stageW = box.maxWidth - PlixSpace.insetScreen * 2;
      final double stage = math.max<double>(base * tall + pad + footHeight, room);
      final double pageW = math.min<double>((stage - pad - footHeight) / tall, stageW * 0.78);
      _stageHeight = stage;
      final double fraction = (pageW + PlixSpace.s4) / stageW;
      if ((fraction - _fraction).abs() > 0.001) {
        final old = _pages;
        _fraction = fraction;
        _pages = PageController(viewportFraction: fraction, initialPage: _current.value);
        if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
      final Widget pages = look == PreviewSwitcherLook.a
          ? PreviewDeck(
              key: ValueKey('deck$shown'),
              model: model,
              // Room for the fan's tilt and the deck's thickness.
              cardWidth: pageW * 0.9,
              page: (context, i) => ResourcePageImage(resourceId: res.id, page: i, sizeBytes: sizeBytes, downloaded: _cachedFile),
              onChanged: (i) => _current.value = i,
              onOpen: () => _open(res),
            )
          : Semantics(
              label: 'Preview of ${res.title}',
              child: Stack(
                children: [
                  PageView.builder(
                    key: ValueKey(_fraction),
                    controller: _pages,
                    itemCount: shown + (more > 0 ? 1 : 0),
                    onPageChanged: (i) {
                      _current.value = i;
                      plixHaptic(PlixHaptics.reorderSlot); // a tick per page, swiped or tapped
                    },
                    itemBuilder: (context, i) => _slide(context, res, i, shown, more, pageW),
                  ),
                  // ‹ › on the edges, over the peeking neighbours: only beside C's map, whose slots are small; B's reel
                  // is a large target of its own.
                  if (look == PreviewSwitcherLook.c)
                    Positioned.fill(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _current,
                        builder: (context, cur, _) {
                          final last = shown + (more > 0 ? 1 : 0) - 1;
                          return Row(
                            children: [
                              PreviewEdgeButton(next: false, visible: cur > 0, onTap: () => _goTo(cur - 1)),
                              const Spacer(),
                              PreviewEdgeButton(next: true, visible: cur < last, onTap: () => _goTo(cur + 1)),
                            ],
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
      return SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: PlixSpace.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: PlixSpace.s2),
            Container(
              height: stage,
              margin: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
              child: Column(
                children: [
                  Expanded(child: pages),
                  PreviewSwitcher(key: ValueKey('switcher-${look.name}-$shown'), look: look, model: model),
                ],
              ),
            ),
            Measure(
              onSize: (s) {
                if (mounted && (s.height - _infoHeight).abs() > 0.5) setState(() => _infoHeight = s.height);
              },
              child: _info(context, res),
            ),
          ],
        ),
      );
    });
  }

  /// A video has no pages to preview: the screen itself, full width, with a big play button; a tap plays it. Nothing
  /// is fetched to draw it.
  Widget _videoStage(BuildContext context, PlixResource res) {
    return LayoutBuilder(builder: (context, box) {
      _stageHeight = (box.maxWidth - PlixSpace.insetScreen * 2) / PlixVideoFrame.aspect;
      return SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: PlixSpace.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: PlixSpace.s2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              child: PressScale(
                onTap: () => _play(res),
                semanticLabel: 'Video, ${res.title}, play',
                child: const PlixVideoFrame(large: true),
              ),
            ),
            _info(context, res),
            // Slides PDF: the video's slides as pages in the Library (iPhone; on-device, no AI)
            if (SlidesPdf.supported)
              Padding(
                padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PlixQuietButton(
                    icon: slidesPdfIcon,
                    label: slidesPdfLabel,
                    onTap: () => showSlidesPdfSheet(context, session: widget.session, video: res, snackAbove: _dockHeight),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _slide(BuildContext context, PlixResource res, int i, int shown, int more, double pageW) {
    final px = PlixTheme.of(context);
    final bool end = i >= shown;
    final Widget face = end
        ? Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(PlixFormat.countNoun(more, 'more page', 'more pages'), style: PlixType.titleLarge.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
              Text('in the download', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
            ],
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
            // The real page (PDF via pdfrx, image, or on iPhone QuickLook's first page of a Word/PowerPoint file); a
            // skeleton while it comes; the file's type and size when it can't be drawn.
            child: ResourcePageImage(
              resourceId: res.id,
              page: i,
              sizeBytes: (res.mb * 1024 * 1024).round(),
              downloaded: _cachedFile,
            ),
          );
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: PlixSpace.s6, bottom: PlixSpace.s5),
        child: AnimatedBuilder(
          animation: _pages!,
          builder: (context, child) {
            double t = 0;
            if (_pages!.hasClients && _pages!.position.haveDimensions && !MediaQuery.disableAnimationsOf(context)) {
              t = (i - (_pages!.page ?? 0.0)).abs().clamp(0.0, 1.0).toDouble();
            }
            // Neighbours recede as they leave the centre.
            return Opacity(opacity: 1 - 0.35 * t, child: Transform.scale(scale: 1 - 0.1 * t, child: child));
          },
          child: GestureDetector(
            onTap: () => _tapPage(i, res),
            behavior: HitTestBehavior.opaque,
            child: Semantics(
              button: !end,
              label: end ? null : 'Page ${i + 1} of $shown in the preview. Open',
              child: SizedBox(
                width: pageW,
                height: pageW * PlixC.cardThumbnailRatio,
                child: face,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _info(BuildContext context, PlixResource res) {
    final px = PlixTheme.of(context);
    final quiet = PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final hasCode = res.courseCode.isNotEmpty &&
        !res.title.toLowerCase().replaceAll(' ', '').contains(res.courseCode.toLowerCase().replaceAll(' ', ''));
    final facts = [
      if (hasCode) res.courseCode,
      if (res.university.isNotEmpty) res.university,
      if (RegExp(r'^\d00$').hasMatch(res.level)) '${res.level} level',
      if (res.isVideo) res.formattedSize else PlixFormat.countNoun(res.pages, 'page', 'pages'),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s7, PlixSpace.insetScreen, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PlixMaterialCard.typeIcon(res.formattedType), size: PlixIcon.sm, color: px.inkMuted),
              const SizedBox(width: PlixSpace.s2),
              // The format when it isn't a PDF, read from the file itself: "Past questions · Word document".
              Text(
                res.isVideo ? 'Video' : [res.formattedType, if (_kind != null && !_kind!.isPdf) _kind!.label].join(' · '),
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: PlixSpace.s3),
          Semantics(header: true, child: Text(res.title, style: PlixType.headlineSmall.copyWith(color: px.ink))),
          Wrap(
            spacing: PlixSpace.s5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Byline(by: res.by, onTap: () => context.push('/explore/profile/${res.by.handle.replaceAll('@', '')}')),
              if (res.helped > 0) Text('Helped ${PlixFormat.countNoun(res.helped, 'student', 'students')}', style: quiet),
            ],
          ),
          Text(facts, style: quiet),
        ],
      ),
    );
  }

  // ---------- the pinned actions: a row of their own, so they can never cover the list ----------
  Widget _dock(BuildContext context, PlixResource res) {
    final px = PlixTheme.of(context);
    final saved = widget.session.savedResources.any((r) => r.id == res.id);
    final ready = _cachedFile != null || widget.session.downloadedResources.any((r) => r.id == res.id);
    final stopped = _stoppedAt;
    final note = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);

    Widget? line;
    if (!_downloading && stopped != null) {
      line = Row(children: [
        const PlixArt('s32-download-failed', width: PlixSpace.s10, height: PlixSpace.s9),
        const SizedBox(width: PlixSpace.s3),
        Expanded(child: Semantics(liveRegion: true, child: Text('Download stopped at $stopped%.', style: note))),
      ]);
    } else if (!_downloading && ready) {
      line = Row(children: [
        Icon(PlixIcons.download, size: PlixIcon.sm, color: px.inkMuted),
        const SizedBox(width: PlixSpace.s3),
        Expanded(child: Text('Ready offline, ${res.formattedSize}', style: note)),
      ]);
    }

    if (res.isVideo) return _videoDock(context, res, saved: saved, ready: ready, line: line);

    Widget main;
    if (_downloading) {
      main = _DownloadPill(progress: _downloadProgress);
    } else if (stopped != null) {
      main = PlixQuietButton(dark: true, expand: true, icon: PlixIcons.download, label: 'Retry', onTap: () => _download(res));
    } else if (ready) {
      main = PlixQuietButton(dark: true, expand: true, icon: PlixIcons.navLibrary, label: 'Open', onTap: () => _open(res));
    } else {
      main = PlixQuietButton(
        dark: true,
        expand: true,
        icon: PlixIcons.download,
        label: 'Download · ${res.formattedSize}',
        onTap: () => _download(res),
      );
    }

    final double gesture = math.max<double>(MediaQuery.viewPaddingOf(context).bottom, PlixC.navCapsuleGestureHeight);
    main = NudgePulse(trigger: _downloadNudge, child: main);
    return Padding(
      key: _dockKey,
      padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, gesture + PlixSpace.s1),
      child: Column(
        children: [
          if (line != null) ...[line, const SizedBox(height: PlixSpace.s3)],
          Row(
            children: [
              if (_downloading)
                PressScale(
                  onTap: () => _toggleBookmark(res),
                  semanticLabel: saved ? 'Bookmarked' : 'Bookmark',
                  child: Container(
                    width: PlixSpace.touchTarget,
                    height: PlixSpace.touchTarget,
                    decoration: ShapeDecoration(color: px.surfaceContainerLow, shape: const StadiumBorder()),
                    child: Icon(saved ? PlixIcons.bookmarkFill : PlixIcons.bookmark, size: PlixIcon.md, color: px.ink),
                  ),
                )
              else
                PlixQuietButton(
                  icon: saved ? PlixIcons.bookmarkFill : PlixIcons.bookmark,
                  label: saved ? 'Bookmarked' : 'Bookmark',
                  onTap: () => _toggleBookmark(res),
                ),
              const SizedBox(width: PlixSpace.s4),
              Expanded(child: main),
            ],
          ),
        ],
      ),
    );
  }

  /// A video's row: Bookmark, Download (gone once it's offline), and Play, the main act, near-black.
  Widget _videoDock(BuildContext context, PlixResource res, {required bool saved, required bool ready, Widget? line}) {
    final px = PlixTheme.of(context);
    final stopped = _stoppedAt;
    final Widget? download = ready && !_downloading
        ? null
        : _downloading
            ? _DownloadPill(progress: _downloadProgress)
            : PlixQuietButton(
                expand: true,
                icon: stopped != null ? PlixIcons.refresh : PlixIcons.download,
                label: stopped != null ? 'Retry' : 'Download',
                onTap: () => _download(res),
              );
    final double gesture = math.max<double>(MediaQuery.viewPaddingOf(context).bottom, PlixC.navCapsuleGestureHeight);
    return Padding(
      key: _dockKey,
      padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, gesture + PlixSpace.s1),
      child: Column(
        children: [
          if (line != null) ...[line, const SizedBox(height: PlixSpace.s3)],
          Row(
            children: [
              PressScale(
                onTap: () => _toggleBookmark(res),
                semanticLabel: saved ? 'Bookmarked' : 'Bookmark',
                child: Container(
                  width: PlixSpace.touchTarget,
                  height: PlixSpace.touchTarget,
                  decoration: ShapeDecoration(color: px.surfaceContainerLow, shape: const StadiumBorder()),
                  child: Icon(saved ? PlixIcons.bookmarkFill : PlixIcons.bookmark, size: PlixIcon.md, color: px.ink),
                ),
              ),
              if (download != null) ...[const SizedBox(width: PlixSpace.s4), Expanded(child: download)],
              const SizedBox(width: PlixSpace.s4),
              Expanded(
                child: NudgePulse(
                  trigger: _downloadNudge,
                  child: PlixQuietButton(dark: true, expand: true, icon: PhosphorIconsFill.play, label: 'Play', onTap: () => _play(res)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Who shared it. A member is their Tag chip; the Plix library (@plix) is the Plix symbol and the handle, as on the
/// result rows (UploaderAvatar, Mikky 2026-11-30), never a stand-in emoji on a borrowed Tag colour.
class _Byline extends StatelessWidget {
  const _Byline({required this.by, required this.onTap});

  final PlixProfile by;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (by.handle != '@plix') {
      return PlixTagChip(emoji: by.emoji, handle: by.handle, color: PlixTagColors.byId(by.colorId), onTap: onTap);
    }
    final px = PlixTheme.of(context);
    return PlixHitArea(
      onTap: onTap,
      child: Semantics(
        button: true,
        onTap: onTap,
        label: '${by.handle}, Plix library',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            UploaderAvatar(by: by, size: PlixSpace.s8),
            const SizedBox(width: PlixSpace.s3),
            Text(by.handle, style: PlixType.labelMedium.copyWith(color: px.ink)),
          ],
        ),
      ),
    );
  }
}

/// The running download: the near-black fills the pill from the left and the words turn light under it.
class _DownloadPill extends StatelessWidget {
  const _DownloadPill({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final pct = (progress * 100).round();
    Widget words(Color c, Color bg) => Container(
          color: bg,
          alignment: Alignment.center,
          child: Text('Downloading $pct%', style: PlixType.labelLarge.copyWith(color: c, fontFeatures: PlixType.tabular)),
        );
    return Semantics(
      label: 'Downloading',
      value: '$pct%',
      excludeSemantics: true,
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        child: SizedBox(
          height: PlixSpace.touchTarget,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: PlixDurations.fast,
            builder: (context, v, _) => Stack(
              fit: StackFit.expand,
              children: [
                words(px.ink, px.surfaceContainerLow),
                ClipRect(clipper: _Fill(v, Directionality.of(context)), child: words(cs.onInverseSurface, cs.inverseSurface)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Fill extends CustomClipper<Rect> {
  const _Fill(this.v, this.dir);
  final double v;
  final TextDirection dir;

  @override
  Rect getClip(Size size) => dir == TextDirection.rtl
      ? Rect.fromLTRB(size.width * (1 - v), 0, size.width, size.height)
      : Rect.fromLTRB(0, 0, size.width * v, size.height);

  @override
  bool shouldReclip(_Fill old) => old.v != v;
}

class _S32Skeleton extends StatelessWidget {
  const _S32Skeleton();

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    const double w = PlixSpace.s14 * 3;
    return Semantics(
      label: 'Loading',
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: PlixSpace.s2),
            Container(
              padding: const EdgeInsets.symmetric(vertical: PlixSpace.s6),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
              child: const PlixSkeleton(width: w, height: w * PlixC.cardThumbnailRatio, radius: PlixRadius.thumbnail),
            ),
            const SizedBox(height: PlixSpace.s7),
            const PlixSkeleton(height: PlixC.skeletonTitleHeight),
            const SizedBox(height: PlixSpace.s4),
            const FractionallySizedBox(widthFactor: 0.8, child: PlixSkeleton(height: PlixC.skeletonTitleHeight)),
            const SizedBox(height: PlixSpace.s4),
            const FractionallySizedBox(widthFactor: 0.6, child: PlixSkeleton()),
          ],
        ),
      ),
    );
  }
}
