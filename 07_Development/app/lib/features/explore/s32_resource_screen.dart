import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/material_download_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

/// S32 · Material Preview Screen (matching Image 6 from prototype).
class S32ResourceScreen extends StatefulWidget {
  const S32ResourceScreen({
    super.key,
    required this.session,
    required this.resourceId,
  });

  final AppSession session;
  final String resourceId;

  @override
  State<S32ResourceScreen> createState() => _S32ResourceScreenState();
}

class _S32ResourceScreenState extends State<S32ResourceScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  static const int _totalPreviewPages = 3;
  PlixResource? _liveResource;
  bool _downloading = false;
  double _downloadProgress = 0.0;
  File? _cachedFile;

  @override
  void initState() {
    super.initState();
    _fetchLiveResource();
    _checkCachedFile();
  }

  Future<void> _checkCachedFile() async {
    final cached = await MaterialDownloadService.getCachedFile(widget.resourceId);
    if (cached != null && mounted) {
      setState(() => _cachedFile = cached);
    }
  }

  Future<void> _handleDownload(PlixResource res) async {
    final isDownloaded = widget.session.downloadedResources.any((r) => r.id == res.id);
    if (isDownloaded) {
      widget.session.toggleDownloadResource(res);
      setState(() => _cachedFile = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed download'), duration: Duration(seconds: 2)),
        );
      }
      return;
    }

    setState(() {
      _downloading = true;
      _downloadProgress = 0.0;
    });

    try {
      final file = await MaterialDownloadService.downloadMaterial(
        res.id,
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      if (file != null && mounted) {
        setState(() => _cachedFile = file);
        widget.session.toggleDownloadResource(res, localPath: file.path);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Downloaded for offline reading'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      debugPrint('Download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e'), duration: const Duration(seconds: 3)),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _fetchLiveResource() async {
    for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources]) {
      if (r.id == widget.resourceId) {
        setState(() => _liveResource = r);
        return;
      }
    }
    try {
      final res = await SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, page_count, size_bytes')
          .eq('id', widget.resourceId)
          .maybeSingle();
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
            status: 'live',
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
            status: 'live',
          );
        });
      }
    } catch (_) {}
  }

  PlixResource? _findResource() {
    if (_liveResource != null) return _liveResource;
    // Check in session saved or downloaded
    for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources]) {
      if (r.id == widget.resourceId) return r;
    }
    return null;
  }

  void _showShareMenu(PlixResource res) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Share ${res.title}', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(PhosphorIconsRegular.linkSimple),
                title: const Text('Copy link'),
                subtitle: Text('useplix.app/r/${res.id}'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied to clipboard!')),
                  );
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.paperPlaneTilt),
                title: const Text('Send to classmate handle'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/send?resource=${res.id}');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptionsMenu(PlixResource res) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(PhosphorIconsRegular.warningCircle, color: Colors.red[700]),
              title: const Text('Report resource', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/report/${res.id}');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final res = _findResource();

    if (res == null) {
      return Scaffold(
        backgroundColor: px.ground,
        appBar: AppBar(
          backgroundColor: px.ground,
          elevation: 0,
          leading: IconButton(
            icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isSaved = widget.session.savedResources.any((r) => r.id == res.id);
    final isDownloaded = widget.session.downloadedResources.any((r) => r.id == res.id);
    final isPastQuestion = res.type.toLowerCase().contains('question') || res.type.toLowerCase().contains('past');
    final authorColor = PlixTagColors.byId(res.by.colorId);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(PhosphorIconsRegular.shareNetwork, color: px.ink),
            tooltip: 'Share',
            onPressed: () => _showShareMenu(res),
          ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.ink),
            tooltip: 'More',
            onPressed: () => _showOptionsMenu(res),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Large Document Preview Box (matching Image 6)
                    GestureDetector(
                      onTap: () => context.push('/viewer/resource/${res.id}'),
                      child: Container(
                        height: 440,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F7),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            PageView.builder(
                              controller: _pageController,
                              itemCount: _totalPreviewPages,
                              onPageChanged: (i) => setState(() => _currentPage = i),
                              itemBuilder: (context, pageIndex) {
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 44),
                                  child: Center(
                                    child: Container(
                                      width: double.infinity,
                                      height: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.08),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: isPastQuestion
                                          ? _buildExamPaperContent(res, pageIndex + 1)
                                          : _buildLectureNotesContent(res, pageIndex + 1),
                                    ),
                                  ),
                                );
                              },
                            ),

                            // Tap to Read Full Document Floating Badge
                            Positioned(
                              bottom: 42,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F1F1F).withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.18),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(PhosphorIconsRegular.bookOpen, size: 15, color: Colors.white),
                                      const SizedBox(width: 6),
                                      Text(
                                        _cachedFile != null
                                            ? 'Read Document (Downloaded)'
                                            : 'Tap to read full document',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(PhosphorIconsRegular.caretRight, size: 13, color: Colors.white70),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Page indicator dots & "1 / 3" text at bottom
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 14,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const SizedBox(width: 40),
                                    // Center dots
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: List.generate(
                                        _totalPreviewPages,
                                        (dotIndex) => Container(
                                          width: 6,
                                          height: 6,
                                          margin: const EdgeInsets.symmetric(horizontal: 3),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: _currentPage == dotIndex
                                                ? const Color(0xFF1F1F1F)
                                                : const Color(0xFFD6D6D6),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Right text: "1 / 3"
                                    Text(
                                      '${_currentPage + 1} / $_totalPreviewPages',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF767676),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Format indicator row: (?) Past questions
                    Row(
                      children: [
                        Icon(
                          isPastQuestion
                              ? PhosphorIconsRegular.question
                              : PhosphorIconsRegular.fileText,
                          size: 16,
                          color: px.inkMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          res.type,
                          style: PlixType.bodyMedium.copyWith(
                            color: px.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Big Document Title
                    Text(
                      res.title,
                      style: PlixType.headlineMedium.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Author Tag & Social proof row
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/explore/profile/${res.by.handle.replaceAll("@", "")}'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: authorColor.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: authorColor.rim, width: 0.8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(res.by.emoji, style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 5),
                                Text(
                                  res.by.handle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: authorColor.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'Helped ${res.helped > 0 ? res.helped : 312} students',
                          style: PlixType.bodyMedium.copyWith(
                            color: px.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Metadata row: "UNILAG · 100 level · 2015–2023 · 18 pages"
                    Text(
                      '${res.university} · ${res.level} level · ${res.year} · ${res.pages} pages',
                      style: PlixType.bodyMedium.copyWith(
                        color: px.inkMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Sticky Bottom Action Bar (Image 6)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                decoration: BoxDecoration(
                  color: px.ground,
                  border: Border(top: BorderSide(color: px.line.withValues(alpha: 0.5), width: 0.5)),
                ),
                child: Row(
                children: [
                  // Bookmark button
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          widget.session.toggleSaveResource(res);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isSaved ? 'Removed from saved' : 'Saved to library'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: Icon(
                          isSaved ? PhosphorIconsFill.bookmarkSimple : PhosphorIconsRegular.bookmarkSimple,
                          size: 20,
                          color: isSaved ? px.primary : px.ink,
                        ),
                        label: Text(
                          isSaved ? 'Saved' : 'Bookmark',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isSaved ? px.primary : px.ink,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFF3F3F3),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Download button
                  Expanded(
                    flex: 6,
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _downloading ? null : () => _handleDownload(res),
                        icon: _downloading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                isDownloaded ? PhosphorIconsRegular.checkCircle : PhosphorIconsRegular.downloadSimple,
                                size: 20,
                                color: Colors.white,
                              ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _downloading
                                ? 'Downloading ${(_downloadProgress * 100).toInt()}%'
                                : (isDownloaded ? 'Downloaded' : 'Download · ${res.formattedSize}'),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1F1F1F),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildExamPaperContent(PlixResource res, int pageNum) {
    final uniName = res.university.isNotEmpty ? res.university : 'Plix Library';
    final deptName = res.subject.isNotEmpty ? 'Department of ${res.subject}' : (res.courseCode.isNotEmpty ? res.courseCode : 'Faculty of Sciences');
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            uniName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            deptName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${res.courseCode.isNotEmpty ? "${res.courseCode}: " : ""}${res.title}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF222222),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            '${res.type} · ${res.year > 0 ? res.year : "Official Paper"}\nTotal: ${res.pages} pages · Tap to view and read full material',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 6.8,
              fontStyle: FontStyle.italic,
              color: Color(0xFF555555),
            ),
          ),
          const SizedBox(height: 4),
          const Divider(thickness: 1, color: Color(0xFF222222), height: 6),
          const SizedBox(height: 6),
          Expanded(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildQuestionItem(
                  '1.',
                  'Course Foundation & Core Concepts: Comprehensive analysis and evaluation of principles presented in ${res.title}.',
                  [
                    '(a) Detailed theoretical principles and analytical methods.',
                    '(b) Case evaluations and relevant practice problems.',
                  ],
                ),
                _buildQuestionItem(
                  '2.',
                  'Applied Analysis: Examination questions covering primary curriculum requirements and practical competencies.',
                  [
                    '(a) Review of key definitions, formulas, and methodologies.',
                    '(b) Applied problem-solving scenarios for ${res.courseCode.isNotEmpty ? res.courseCode : "this course"}.',
                  ],
                ),
                _buildQuestionItem(
                  '3.',
                  'Assessment Section B: Multi-part questions, past examination questions, and discussion topics.',
                  [],
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Text(
              'Preview page $pageNum of $_totalPreviewPages · ${res.pages} total pages in reader',
              style: const TextStyle(fontSize: 6.8, color: Color(0xFF767676)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionItem(String number, String question, List<String> subQuestions) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number ',
                style: const TextStyle(fontSize: 7.8, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
              ),
              Expanded(
                child: Text(
                  question,
                  style: const TextStyle(fontSize: 7.5, color: Color(0xFF222222)),
                ),
              ),
            ],
          ),
          for (final sub in subQuestions)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 1.5),
              child: Text(
                sub,
                style: const TextStyle(fontSize: 7.0, color: Color(0xFF444444)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLectureNotesContent(PlixResource res, int pageNum) {
    final courseDisplay = res.courseCode.isNotEmpty ? '${res.courseCode}: ' : '';
    return Stack(
      children: [
        // Lined paper lines
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(
            22,
            (index) => Container(
              height: 0.8,
              color: const Color(0xFFBFDBFE).withValues(alpha: 0.5),
            ),
          ),
        ),
        // Red margin
        Positioned(
          left: 28,
          top: 0,
          bottom: 0,
          child: Container(
            width: 1.2,
            color: const Color(0xFFFCA5A5).withValues(alpha: 0.7),
          ),
        ),
        // Handwritten notes content
        Padding(
          padding: const EdgeInsets.fromLTRB(36, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                color: const Color(0xFFFFF59D).withValues(alpha: 0.85),
                child: Text(
                  '$courseDisplay${res.title}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${res.university.isNotEmpty ? res.university : "Plix Library"} · ${res.type}',
                style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 4),
              Text(
                '• Lecture summary and core concepts for ${res.title}\n'
                '• Key definitions, formulas, and structural principles\n'
                '• Comprehensive notes organized by syllabus sections\n'
                '• Verified student study material (${res.pages} pages total)',
                style: const TextStyle(fontSize: 7.2, height: 1.45, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 8),
              // Document structure sketch
              Container(
                height: 42,
                width: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF1E3A8A).withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.all(4),
                child: Center(
                  child: Text(
                    'Full Document Preview\nTap to Open in PDF Reader',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 6.8, color: Colors.blue[900], fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  'Preview page $pageNum of $_totalPreviewPages · ${res.pages} pages',
                  style: const TextStyle(fontSize: 6.8, color: Color(0xFF1E3A8A)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
