import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/material_download_service.dart';
import '../../core/services/open_tracker.dart';
import '../guide/guide_progress.dart';
import '../../core/services/resource_file_type.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/download_logo.dart';
import '../../ui/sideways.dart';
import '../../ui/plix_snack.dart';
import '../../ui/share_origin.dart';
import '../../core/services/share_as_pdf.dart';
import '../../core/services/share_stamp.dart';
import 'widgets/viewer_pdf_pages.dart';
import 'widgets/viewer_focus_pages.dart';
import 'widgets/resource_file_view.dart';

/// S33 · Document & Study Material Viewer
/// - A PDF: the PDF itself (pdfrx), continuous scroll; a tap goes full screen, one page at a time. The floating "5 / 19"
///   counter opens the jump sheet (viewer_jump_sheet.dart). Full screen swaps the counter for the page strip
///   (viewer_page_strip.dart): drag along its thumbnails to scrub; its "5 / 19" opens the same jump sheet.
/// - Anything else (Word, PowerPoint, images …): ResourceFileView — QuickLook on iPhone, the image, or the file card.
///   "Study Notes" (the PDF's or deck's extracted text) was retired on 2026-12-01: too many files didn't extract.
class S33ViewerScreen extends StatefulWidget {
  const S33ViewerScreen({
    super.key,
    required this.session,
    required this.kind,
    required this.id,
    this.initialPage = 1,
  });

  final AppSession session;
  final String kind; // 'doc' or 'resource'
  final String id;
  final int initialPage;

  @override
  State<S33ViewerScreen> createState() => _S33ViewerScreenState();
}

class _S33ViewerScreenState extends State<S33ViewerScreen> {
  int _currentPage = 1;
  int _totalPages = 1;
  bool _isLoading = true;
  double _progress = 0.0;
  String? _error;
  File? _localFile;
  bool _isPdf = true;
  String _displayTitle = 'Study Material';
  String? _byHandle; // the publisher, for the Shared on Plix stamp
  PageController? _pageController;

  /// The page the reader was on before their last jump: the jump sheet's way back ("Last read"). Survives going in and
  /// out of full screen, which rebuilds the page views.
  int? _jumpedFrom;

  @override
  void initState() {
    super.initState();
    Sideways.allow(); // sideways allowed while reading/watching
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: widget.initialPage > 0 ? widget.initialPage - 1 : 0);
    _loadMaterial();
  }

  /// The real title and publisher for a resource that isn't cached on the phone (Mikky, 2026-12-01: the viewer and
  /// shares said "Study Material" instead of the note's name).
  Future<void> _fetchTitle(String id) async {
    try {
      final row = await SupabaseConfig.client
          .from('resources')
          .select('title, publisher:profiles!resources_publisher_id_fkey(handle)')
          .eq('id', id)
          .maybeSingle();
      if (!mounted || row == null) return;
      final title = (row['title'] as String?)?.trim();
      final pub = row['publisher'];
      setState(() {
        if (title != null && title.isNotEmpty) _displayTitle = title;
        final h = pub is Map ? pub['handle'] as String? : null;
        if (h != null && h.isNotEmpty) _byHandle = h.startsWith('@') ? h : '@$h';
      });
    } catch (e) {
      debugPrint('viewer title: $e');
    }
  }

  @override
  void dispose() {
    Sideways.release();
    if (_immersive) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // never leave the status bar hidden
    _pageController?.dispose();
    super.dispose();
  }

  Future<bool> _checkIfPdf(File file) async {
    try {
      final headerBytes = await file.openRead(0, 4).first;
      return headerBytes.length >= 4 &&
          headerBytes[0] == 0x25 && // %
          headerBytes[1] == 0x50 && // P
          headerBytes[2] == 0x44 && // D
          headerBytes[3] == 0x46;   // F
    } catch (_) {
      return false;
    }
  }

  Future<void> _handleFileLoaded(File file) async {
    if (widget.kind == 'resource') OpenTracker.recordOpen(widget.id); // a real open of a shared resource; never blocks
    if (widget.kind == 'resource') GuideProgress.instance.markDone(GuideStep.open); // the guide's "Open a note"
    if (widget.kind == 'resource') _fileKind = await ResourceFileType.of(file); // the real type, by its bytes
    // A PDF opens in the Original PDF view (pdfrx counts its pages). Anything else goes to ResourceFileView in build.
    final isPdf = await _checkIfPdf(file);
    if (!mounted) return;
    setState(() {
      _localFile = file;
      _isPdf = isPdf;
      _isLoading = false;
    });
  }

  Future<void> _loadMaterial() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final targetId = widget.id;
    File? existingFile;

    if (widget.kind == 'doc') {
      try {
        final doc = widget.session.documents.firstWhere((d) => d.id == targetId);
        _displayTitle = doc.title;
        if (doc.pageImages.isNotEmpty) {
          final candidate = File(doc.pageImages.first);
          if (candidate.existsSync() && candidate.lengthSync() > 0) {
            existingFile = candidate;
          }
        }
      } catch (_) {}
    } else {
      try {
        final res = widget.session.downloadedResources.firstWhere(
          (r) => r.id == targetId,
          orElse: () => widget.session.savedResources.firstWhere(
            (r) => r.id == targetId,
            orElse: () => PlixResource(
              id: targetId,
              title: 'Study Material',
              type: 'Lecture notes',
              university: '',
              mb: 0,
              pages: 1,
              by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            ),
          ),
        );
        _displayTitle = res.title;
        _byHandle = res.by.handle;
        if (res.title == 'Study Material') _fetchTitle(targetId); // not in any local list: ask the server
      } catch (_) {}
    }

    // 1. Fast-path: use known local file if available
    if (existingFile != null) {
      await _handleFileLoaded(existingFile);
      return;
    }

    // 2. If this is a local notebook document, render directly without remote cache check
    if (widget.kind == 'doc') {
      try {
        final doc = widget.session.documents.firstWhere((d) => d.id == targetId);
        _totalPages = doc.pages > 0 ? doc.pages : 1;
      } catch (_) {}
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPdf = false;
        });
      }
      return;
    }

    // 3. Fast-path: check locally cached downloaded files (for Explore resources)
    final cached = await MaterialDownloadService.getCachedFile(targetId);
    if (cached != null && cached.existsSync() && cached.lengthSync() > 0) {
      await _handleFileLoaded(cached);
      return;
    }

    // 4. Download from Cloudflare R2 via Supabase RPC
    try {
      final file = await MaterialDownloadService.downloadMaterial(
        targetId,
        onProgress: (p) {
          // one rebuild per whole percent, not one per 64 KB chunk
          if (mounted && (p * 100).floor() != (_progress * 100).floor()) setState(() => _progress = p);
        },
      );

      if (file == null || !file.existsSync() || file.lengthSync() == 0) {
        throw Exception('The requested study material could not be downloaded.');
      }

      await _handleFileLoaded(file);
    } catch (e) {
      debugPrint('Error loading material in S33: $e');
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _safeShare(BuildContext button) async {
    if (_localFile == null) return;
    final origin = shareOrigin(button); // read before the stamping wait
    try {
      // PRD FR-PUB-23: a public resource is stamped "Shared on Plix by @publisher"; a private document shares clean
      final isRes = widget.kind == 'resource';
      // always a PDF: a photo resource becomes a one-page PDF first (then it can carry the stamp too)
      final asPdf = await ShareAsPdf.ensure(_localFile!.path, title: _displayTitle);
      final shared = isRes
          ? await ShareStamp.stampedCopy(
              pdfPath: asPdf,
              handle: _byHandle ?? '@plix',
              link: ShareStamp.link(resourceId: widget.id, live: const bool.fromEnvironment('SHARE_LINK_LIVE')),
            )
          : await ShareStamp.stampedCopy(pdfPath: asPdf, handle: widget.session.userProfile.handle); // own docs too
      final named = await ShareAsPdf.named(shared, title: _displayTitle);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(named, mimeType: 'application/pdf')],
        text: _displayTitle,
        sharePositionOrigin: origin,
      );
    } on MissingPluginException {
      if (mounted) {
        showPlixSnack(context, 'Sharing requires restarting the app (flutter run).');
      }
    } catch (e) {
      debugPrint('Share exception: $e');
      if (mounted) {
        showPlixSnack(context, 'Could not open share: $e');
      }
    }
  }

  /// What a resource's file really is (the library is mixed: Word, PowerPoint, images …).
  ResourceFileKind? _fileKind;

  @override
  Widget build(BuildContext context) {
    // Not a PDF: QuickLook on iPhone (Word and PowerPoint drawn natively), the image itself, or, on Android, the file
    // card with "Open with…" (ResourceFileView).
    final kind = _fileKind;
    if (!_isLoading && _error == null && _localFile != null && kind != null && !kind.isPdf) {
      return ResourceFileView(file: _localFile!, kind: kind, title: _displayTitle);
    }
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    // S33 design: back, the title on up to two lines (the viewer has nowhere else for it), Share; a hairline under the
    // bar. Page numbers live in the counter over the pages (tap it to jump).
    return Scaffold(
      backgroundColor: px.surfaceContainer,
      // full screen: a tap on the pages hides the bar, another tap brings it back (Mikky, 2026-12-01)
      appBar: _immersive ? null : AppBar(
        backgroundColor: px.background,
        elevation: 0,
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(
          tooltip: 'Close viewer',
          icon: Icon(PlixIcons.back, color: px.ink),
          onPressed: () => context.pop(),
        ),
        titleSpacing: 0,
        title: Text(
          _displayTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: PlixType.titleMedium.copyWith(color: px.ink),
        ),
        actions: [
          Builder(
            builder: (button) => IconButton(
              icon: Icon(PlixIcons.share, color: px.ink),
              tooltip: 'Share',
              onPressed: _localFile == null ? null : () => _safeShare(button),
            ),
          ),
          const SizedBox(width: PlixC.appBarPaddingX),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(PlixSpace.s1 / 2),
          child: Container(height: PlixSpace.s1 / 2, color: px.line), // the bar's hairline
        ),
      ),
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => _tapFrom = e.position,
        onPointerUp: (e) {
          final from = _tapFrom;
          _tapFrom = null;
          // a tap on the page counter is the counter's (it opens the jump sheet), not "go full screen"
          if (_chromeTap) {
            _chromeTap = false;
            return;
          }
          // a tap, not a scroll or pinch: toggle full screen. Focus mode handles its own taps (it has to tell a tap
          // from half of a double-tap zoom), so it's left alone here.
          if (_inFocusMode) return;
          if (from != null && (e.position - from).distance < kTouchSlop && !_isLoading && _localFile != null) _toggleImmersive();
        },
        onPointerCancel: (_) {
          _tapFrom = null;
          _chromeTap = false;
        },
        child: _buildBody(px, dark),
      ),
    );
  }

  bool _immersive = false;
  Offset? _tapFrom;

  /// Set when a pointer goes down on the page counter; the next pointer up then doesn't toggle full screen.
  bool _chromeTap = false;

  /// Full screen on the Original PDF: one page at a time (ViewerPdfFocus) instead of the continuous scroll.
  bool get _inFocusMode => _immersive && _isPdf && !_isLoading && _error == null && _localFile != null;

  void _toggleImmersive() {
    setState(() => _immersive = !_immersive);
    SystemChrome.setEnabledSystemUIMode(_immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  Widget _buildBody(PlixThemeData px, bool dark) {
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // the Plix logo fills with water as the file downloads (was a spinner)
              Semantics(
                label: _progress > 0 ? 'Downloading, ${(_progress * 100).toInt()} percent' : 'Downloading',
                child: DownloadLogo(progress: _progress),
              ),
              const SizedBox(height: PlixSpace.s6),
              Text(
                _displayTitle,
                textAlign: TextAlign.center,
                style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _progress > 0
                    ? 'Downloading · ${(_progress * 100).toInt()}%'
                    : 'Downloading…',
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.warningCircle, size: 48, color: px.error),
              const SizedBox(height: 14),
              Text(
                'Could not load material',
                style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _loadMaterial,
                icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_localFile == null) {
      if (widget.kind == 'doc') {
        return _buildNotebookDocViewer(px, dark);
      }
      return const SizedBox.shrink();
    }

    // The PDF itself. Full screen focuses on one page; leaving it rebuilds the scroll at the page the reader ended on.
    if (_isPdf) {
      final lastRead = _jumpedFrom ?? widget.initialPage;
      void jumped(int from, int to) {
        _jumpedFrom = from;
        _currentPage = to;
      }

      if (_immersive) {
        return ViewerPdfFocus(
          path: _localFile!.path,
          title: _displayTitle,
          initialPage: _currentPage > 0 ? _currentPage : 1,
          lastRead: lastRead,
          onPage: (page, total) {
            _currentPage = page;
            _totalPages = total;
          },
          onJumped: jumped,
          onTap: _toggleImmersive,
        );
      }
      return ViewerPdfPages(
        path: _localFile!.path,
        title: _displayTitle,
        initialPage: _currentPage > 0 ? _currentPage : 1,
        lastRead: lastRead,
        onPage: (page, total) {
          _currentPage = page;
          _totalPages = total;
        },
        onJumped: jumped,
        onChrome: () => _chromeTap = true,
      );
    }

    // Not a PDF and not a resource with a known type (a notebook document's file): its card.
    return _buildNonPdfCard(px, dark);
  }

  Widget _buildNonPdfCard(PlixThemeData px, bool dark) {
    final fileSizeMb = (_localFile!.lengthSync() / (1024 * 1024)).toStringAsFixed(2);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: px.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: px.hairline),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: px.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(PhosphorIconsRegular.fileDoc, size: 32, color: px.primary),
              ),
              const SizedBox(height: 18),
              Text(
                _displayTitle,
                textAlign: TextAlign.center,
                style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Document · $fileSizeMb MB · Offline ready',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 24),
              Builder(
                builder: (button) => ElevatedButton.icon(
                onPressed: () => _safeShare(button),
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
                label: const Text('Open in Document Reader / Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.inverseSurface,
                  foregroundColor: Theme.of(context).colorScheme.onInverseSurface,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotebookDocViewer(PlixThemeData px, bool dark) {
    PlixDocument? doc;
    try {
      doc = widget.session.documents.firstWhere((d) => d.id == widget.id);
    } catch (_) {}

    final pagesCount = doc?.pages ?? _totalPages;
    final courseCode = doc?.courseCode ?? 'NOTE';

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController ??= PageController(initialPage: _currentPage > 0 ? _currentPage - 1 : 0),
            itemCount: pagesCount,
            onPageChanged: (idx) {
              setState(() => _currentPage = idx + 1);
            },
            itemBuilder: (context, index) {
              final pageNum = index + 1;
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E5E8), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Red margin line on left
                      Positioned(
                        left: 36,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 1.5, color: const Color(0xFFF28B82)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(48, 24, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  courseCode,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E1E1E),
                                  ),
                                ),
                                Text(
                                  'Page $pageNum of $pagesCount',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _displayTitle,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E1E1E),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                            // Ruled lines simulating handwritten notes
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final numLines = (constraints.maxHeight / 26).floor();
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (int i = 0; i < numLines; i++) ...[
                                        const SizedBox(height: 20),
                                        Container(
                                          height: 0.7,
                                          color: const Color(0xFFDDE6F5),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom Page Selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: px.background,
            border: Border(top: BorderSide(color: px.hairline)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretLeft),
                color: px.ink,
                onPressed: _currentPage > 1
                    ? () {
                        _pageController?.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Text(
                'Page $_currentPage of $pagesCount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: px.ink,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretRight),
                color: px.ink,
                onPressed: _currentPage < pagesCount
                    ? () {
                        _pageController?.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
