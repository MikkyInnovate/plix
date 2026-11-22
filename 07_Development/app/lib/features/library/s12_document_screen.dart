import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import 'widgets/notebook_page_thumbnail.dart';

/// S12 · Document View (Album B header, 3-column handwritten page grid)
/// Matches Image 2 from prototype.
class S12DocumentScreen extends StatefulWidget {
  const S12DocumentScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S12DocumentScreen> createState() => _S12DocumentScreenState();
}

class _S12DocumentScreenState extends State<S12DocumentScreen> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void didUpdateWidget(S12DocumentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {}

    try {
      final res = widget.session.downloadedResources.firstWhere((r) => r.id == widget.docId);
      final rawCourse = res.courseCode.isNotEmpty
          ? res.courseCode
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(res.title)?.group(1) ?? '');
      final course = rawCourse.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      return PlixDocument(
        id: res.id,
        title: res.title,
        pages: res.pages,
        mb: res.mb,
        updatedAt: DateTime.now(),
        status: 'private',
        courseCode: course,
        folder: course.isNotEmpty ? course : null,
      );
    } catch (_) {}

    try {
      final res = widget.session.savedResources.firstWhere((r) => r.id == widget.docId);
      final rawCourse = res.courseCode.isNotEmpty
          ? res.courseCode
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(res.title)?.group(1) ?? '');
      final course = rawCourse.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      return PlixDocument(
        id: res.id,
        title: res.title,
        pages: res.pages,
        mb: res.mb,
        updatedAt: DateTime.now(),
        status: 'private',
        courseCode: course,
        folder: course.isNotEmpty ? course : null,
      );
    } catch (_) {}

    if (widget.docId == 'mth101') {
      return PlixDocument(
        id: 'mth101',
        title: 'MTH 101 notes',
        pages: 4,
        mb: 0.7,
        updatedAt: DateTime(2026, 11, 3, 12, 0),
        status: 'private',
        courseCode: 'MTH 101',
        sessions: [
          ClassSession(date: DateTime(2026, 11, 3, 12, 0), pageCount: 4),
        ],
      );
    }

    return null;
  }

  void _showAddPagesSheet(PlixDocument doc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add pages to ${doc.title}',
                style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(PhosphorIconsRegular.scan, color: Theme.of(context).primaryColor),
                title: const Text('Scan with camera'),
                subtitle: const Text('Add pages from today’s class'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/scan?target=${doc.id}');
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.fileArrowUp, color: Theme.of(context).primaryColor),
                title: const Text('Import PDF or photos'),
                subtitle: const Text('Select files from device'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/import?target=${doc.id}');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMoreMenu(PlixDocument doc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(PhosphorIconsRegular.paperPlaneTilt),
                title: const Text('Send to classmate'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/send?doc=${doc.id}');
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.pencilSimple),
                title: const Text('Rename document'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.trash, color: Colors.red),
                title: const Text('Delete', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.session.deleteDocument(doc.id);
                  context.pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final doc = _findDoc();

    if (doc == null) {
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
        body: const Center(child: Text('Document not found')),
      );
    }

    final pageCount = doc.pages > 0 ? doc.pages.clamp(1, 40) : 1;

    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final gestureBand = viewPaddingBottom > 0 ? viewPaddingBottom : 16.0;
    // Position directly above the bottom navigation bar
    final buttonsBottom = gestureBand + 76.0;
    final scrollBottomPadding = buttonsBottom + 64.0;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink, size: 24),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/library');
            }
          },
        ),
        actions: [
          IconButton(
            icon: Icon(PhosphorIconsRegular.paperPlaneTilt, color: px.ink, size: 22),
            tooltip: 'Send to classmate',
            onPressed: () => context.push('/send?doc=${doc.id}'),
          ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.ink, size: 22),
            tooltip: 'More',
            onPressed: () => _showMoreMenu(doc),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Scrollable Document Body
          SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, scrollBottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  doc.title,
                  style: PlixType.headlineMedium.copyWith(
                    color: px.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 26,
                  ),
                ),
                const SizedBox(height: 6),

                // Subtitle Row: facts on left, Edit pages button on right
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${doc.pages} pages · ${doc.mb} MB · 1 class',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    // Edit pages pill button matching Image 2
                    GestureDetector(
                      onTap: () => context.push('/edit-pages/${doc.id}'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.pencilSimple,
                              size: 16,
                              color: px.ink,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit pages',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: px.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Centered Date Separator: ────── Thu 12:00 ──────
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 0.8,
                        color: const Color(0xFFE0E0E0),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Thu 12:00',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF757575),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 0.8,
                        color: const Color(0xFFE0E0E0),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3-Column Page Grid matching Image 2
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: pageCount,
                  itemBuilder: (context, index) {
                    final pageNum = index + 1;
                    return NotebookPageThumbnail(
                      pageNumber: pageNum,
                      title: doc.title,
                      subtitle: doc.courseCode,
                      onTap: () => context.push('/viewer/doc/${doc.id}?page=$pageNum'),
                    );
                  },
                ),
              ],
            ),
          ),

          // Floating Action Buttons matching Image 2:
          // [ ↑ Publish ] pill and [ 📄+ ] square button
          Positioned(
            left: 0,
            right: 0,
            bottom: buttonsBottom,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Black Publish Pill Button
                GestureDetector(
                  onTap: () => context.push('/publish/${doc.id}'),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F1F1F),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          PhosphorIconsRegular.arrowUp,
                          size: 18,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Publish',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Document Plus Button
                GestureDetector(
                  onTap: () => _showAddPagesSheet(doc),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.filePlus,
                      size: 22,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
