import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import 'widgets/notebook_page_thumbnail.dart';

/// S13 · Edit Pages Screen
/// Matches Image 3 from prototype.
class S13EditPagesScreen extends StatefulWidget {
  const S13EditPagesScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S13EditPagesScreen> createState() => _S13EditPagesScreenState();
}

class _S13EditPagesScreenState extends State<S13EditPagesScreen> {
  final Set<int> _selectedPages = {};

  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {
      return widget.session.documents.isNotEmpty ? widget.session.documents.first : null;
    }
  }

  void _togglePage(int pageNum) {
    setState(() {
      if (_selectedPages.contains(pageNum)) {
        _selectedPages.remove(pageNum);
      } else {
        _selectedPages.add(pageNum);
      }
    });
  }

  void _deleteSelected(PlixDocument doc) {
    if (_selectedPages.isEmpty) return;
    final count = _selectedPages.length;
    final remaining = (doc.pages - count).clamp(1, 1000);
    final updated = doc.copyWith(pages: remaining);
    final index = widget.session.documents.indexWhere((d) => d.id == doc.id);
    if (index != -1) {
      widget.session.update((s) {
        s.documents[index] = updated;
      });
    }
    setState(() {
      _selectedPages.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted $count ${count == 1 ? "page" : "pages"}'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final doc = _findDoc() ??
        PlixDocument(
          id: widget.docId,
          title: 'MTH 101 notes',
          pages: 4,
          mb: 0.7,
          updatedAt: DateTime(2026, 11, 3, 12, 0),
          status: 'private',
        );

    final pageCount = doc.pages.clamp(1, 4);
    final hasSelection = _selectedPages.isNotEmpty;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink, size: 24),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Edit pages',
          style: PlixType.titleLarge.copyWith(
            color: px.ink,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: const Text(
              'Done',
              style: TextStyle(
                color: Color(0xFF9A4B9F),
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Scrollable grid area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subtitle / hint matching Image 3
                    const Text(
                      'Tap pages to select them. Hold one to move it.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 16),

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

                    // 3-Column Page Grid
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
                        final isSel = _selectedPages.contains(pageNum);
                        return NotebookPageThumbnail(
                          pageNumber: pageNum,
                          isSelected: isSel,
                          onTap: () => _togglePage(pageNum),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Tools Toolbar matching Image 3
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFEEEEEE), width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left: Selection Status
                  Text(
                    hasSelection
                        ? '${_selectedPages.length} selected'
                        : 'Nothing selected',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: hasSelection ? FontWeight.w600 : FontWeight.w400,
                      color: hasSelection ? Colors.black : const Color(0xFF9E9E9E),
                    ),
                  ),

                  // Right: Rotate & Delete Actions
                  Row(
                    children: [
                      // Rotate
                      InkWell(
                        onTap: hasSelection ? () {} : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.arrowsClockwise,
                                size: 18,
                                color: hasSelection ? Colors.black : const Color(0xFFBDBDBD),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Rotate',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: hasSelection ? Colors.black : const Color(0xFFBDBDBD),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Delete
                      InkWell(
                        onTap: hasSelection ? () => _deleteSelected(doc) : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.trash,
                                size: 18,
                                color: hasSelection ? Colors.red : const Color(0xFFBDBDBD),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Delete',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: hasSelection ? Colors.red : const Color(0xFFBDBDBD),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
