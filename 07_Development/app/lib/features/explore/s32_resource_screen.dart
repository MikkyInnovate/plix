import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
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

  @override
  void initState() {
    super.initState();
    _fetchLiveResource();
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
          .select('id, title, type, course_code_display, page_count, size_bytes, thumb_path, published_at')
          .eq('id', widget.resourceId)
          .maybeSingle();
      if (res != null && mounted) {
        final m = res;
        setState(() {
          _liveResource = PlixResource(
            id: m['id'] as String? ?? widget.resourceId,
            title: m['title'] as String? ?? 'Study Material',
            type: m['type'] as String? ?? 'lecture_notes',
            university: widget.session.chosenUniversity,
            mb: double.parse(((m['size_bytes'] as int? ?? 1048576) / (1024 * 1024)).toStringAsFixed(2)),
            pages: m['page_count'] as int? ?? 1,
            by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            courseCode: m['course_code_display'] as String? ?? '',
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

    if (widget.resourceId == 'shared_mth101' || widget.resourceId == 's1') {
      return PlixResource(
        id: 'shared_mth101',
        title: 'MTH 101 Lecture Notes',
        type: 'Lecture notes',
        university: widget.session.chosenUniversity,
        mb: 0.1,
        pages: 1,
        by: const PlixProfile(handle: '@verified_source', emoji: '📚', colorId: 'iris'),
        courseCode: 'MTH 101',
        helped: 80,
        subject: 'Mathematics',
      );
    }

    return PlixResource(
      id: widget.resourceId,
      title: 'Course Material (${widget.resourceId})',
      type: 'Past questions',
      university: widget.session.chosenUniversity,
      mb: 1.5,
      pages: 12,
      by: const PlixProfile(handle: '@verified_source', emoji: '📚', colorId: 'iris'),
      courseCode: 'MTH 101',
      helped: 12,
      subject: widget.session.chosenDepartment,
    );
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
        appBar: AppBar(leading: const BackButton()),
        body: const Center(child: Text('Resource not found')),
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
                    Container(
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
                        onPressed: () {
                          widget.session.toggleDownloadResource(res);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isDownloaded ? 'Removed download' : 'Downloaded for offline reading'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: Icon(
                          isDownloaded ? PhosphorIconsRegular.checkCircle : PhosphorIconsRegular.downloadSimple,
                          size: 20,
                          color: Colors.white,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            isDownloaded ? 'Downloaded' : 'Download · ${res.formattedSize}',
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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'University of Lagos',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Department of ${res.subject.isNotEmpty ? res.subject : "Mathematics"}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${res.courseCode}: ${res.title}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: Color(0xFF222222),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'First semester examinations, 2022/2023 session\nTime allowed: 2 hours. Answer any four questions.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 6.5,
              fontStyle: FontStyle.italic,
              color: Color(0xFF555555),
            ),
          ),
          const SizedBox(height: 4),
          const Divider(thickness: 1, color: Color(0xFF222222), height: 6),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildQuestionItem('1.', 'Evaluate lim (x→2) of (x² - 4)/(x - 2).', [
                  '(a) Solve 2x² + x - 6 = 0 using the formula method.',
                  '(b) Expand (1 + 2x)⁵ up to the term in x³.',
                ]),
                _buildQuestionItem('2.', 'Find the sum of the first 20 terms of the AP 3, 7, 11, ...', []),
                _buildQuestionItem('3.', 'If A = {1, 2, 3, 4} and B = {3, 4, 5}, find A ∪ B and A ∩ B.', []),
                _buildQuestionItem('4.', 'Show that sin²θ + cos²θ = 1.', [
                  '(a) Differentiate y = x³ - 4x from first principles.',
                ]),
                _buildQuestionItem('5.', 'Simplify log₃ 8 + log₃ 4 - log₃ 2.', []),
                _buildQuestionItem('6.', 'Differentiate y = x³ - 4x from first principles.', []),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Text(
              'Page $pageNum of $_totalPreviewPages',
              style: const TextStyle(fontSize: 6.5, color: Color(0xFF767676)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionItem(String number, String question, List<String> subQuestions) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number ',
                style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
              ),
              Expanded(
                child: Text(
                  question,
                  style: const TextStyle(fontSize: 7.2, color: Color(0xFF222222)),
                ),
              ),
            ],
          ),
          for (final sub in subQuestions)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 1),
              child: Text(
                sub,
                style: const TextStyle(fontSize: 6.8, color: Color(0xFF444444)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLectureNotesContent(PlixResource res, int pageNum) {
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
              Text(
                res.title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hypothesis Testing & Decision Rules:',
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 4),
              const Text(
                '• Null Hypothesis H₀: μ = μ₀ (assumed true until proven otherwise)\n'
                '• Alternative Hypothesis H₁: μ ≠ μ₀ (two-tailed test)\n'
                '• Test statistic: Z = (X̄ - μ₀) / (σ / √n) ~ N(0, 1)\n'
                '• Reject H₀ if |Z| > Z_{α/2} where α is the significance level (typically 0.05).',
                style: TextStyle(fontSize: 7, height: 1.5, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(height: 8),
              // Parabolic curve / normal distribution sketch
              Container(
                height: 48,
                width: 140,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF1E3A8A).withValues(alpha: 0.5)),
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          'Normal Curve\nRejection Regions',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 6, color: Colors.red[700], fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  'Page $pageNum of $_totalPreviewPages',
                  style: const TextStyle(fontSize: 7, color: Color(0xFF1E3A8A)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
