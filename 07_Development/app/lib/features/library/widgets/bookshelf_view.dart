import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../data/models/models.dart';
import 'notebook_page_thumbnail.dart';

/// Bookshelf with vertical standing spines, bookends, and realistic book-pull transition.
/// Matches Image 1 from prototype.
class BookshelfView extends StatefulWidget {
  const BookshelfView({
    super.key,
    required this.documents,
    required this.onOpenDocument,
  });

  final List<PlixDocument> documents;
  final void Function(PlixDocument doc) onOpenDocument;

  @override
  State<BookshelfView> createState() => _BookshelfViewState();
}

class _BookshelfViewState extends State<BookshelfView> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  PlixDocument? _animatingDoc;
  Offset _animStartOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _triggerBookPull(PlixDocument doc, Offset globalPos) {
    setState(() {
      _animatingDoc = doc;
      _animStartOffset = globalPos;
    });

    _animController.forward(from: 0.0).then((_) {
      if (mounted) {
        widget.onOpenDocument(doc);
        setState(() {
          _animatingDoc = null;
        });
        _animController.reset();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final docs = widget.documents;
    final primaryDoc = docs.isNotEmpty
        ? docs.first
        : PlixDocument(
            id: 'mth101',
            title: 'MTH 101 notes',
            pages: 4,
            mb: 0.7,
            updatedAt: DateTime(2026, 11, 3, 12, 0),
            status: 'private',
            sessions: [
              ClassSession(date: DateTime(2026, 11, 3, 12, 0), pageCount: 4),
            ],
          );

    return Stack(
      children: [
        // The Shelf & Spines
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Vertical Book Spine (MTH 101)
                    Builder(
                      builder: (spineCtx) {
                        return GestureDetector(
                          onTap: () {
                            final renderBox = spineCtx.findRenderObject() as RenderBox?;
                            final pos = renderBox?.localToGlobal(Offset.zero) ?? const Offset(24, 180);
                            _triggerBookPull(primaryDoc, pos);
                          },
                          child: Opacity(
                            opacity: _animatingDoc?.id == primaryDoc.id ? 0.0 : 1.0,
                            child: _buildBookSpine(primaryDoc),
                          ),
                        );
                      },
                    ),

                    const SizedBox(width: 8),

                    // Bookend (L-shaped metal/grey bracket matching Image 1)
                    _buildBookend(),
                  ],
                ),
              ),

              // Horizontal shelf ledge running full width (Image 1)
              Container(
                height: 8,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4E4E4),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 2,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Animated Drop / Pull Overlay
        if (_animatingDoc != null)
          AnimatedBuilder(
            animation: _animController,
            builder: (context, _) {
              return _buildPullOverlay(context, _animatingDoc!);
            },
          ),
      ],
    );
  }

  /// Vertical book spine matching Image 1: coral red, rotated "MTH 101", page count "4".
  Widget _buildBookSpine(PlixDocument doc) {
    const spineColor = Color(0xFFE56A5E);

    return Container(
      width: 34,
      height: 180,
      decoration: BoxDecoration(
        color: spineColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(5),
          topRight: Radius.circular(5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 5,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top spine details: "MTH 101"
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: RotatedBox(
              quarterTurns: 1,
              child: Text(
                doc.title.split(' ').take(2).join(' ').toUpperCase(), // "MTH 101"
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),

          // Bottom spine details: Page count "4"
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${doc.pages}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// L-shaped bookend matching Image 1
  Widget _buildBookend() {
    return SizedBox(
      height: 110,
      width: 32,
      child: Stack(
        children: [
          // Vertical bar
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              width: 7,
              height: 100,
              decoration: const BoxDecoration(
                color: Color(0xFFBDBDBD),
                borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
              ),
            ),
          ),
          // Horizontal base foot
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              width: 28,
              height: 7,
              decoration: const BoxDecoration(
                color: Color(0xFFBDBDBD),
                borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 3D Drop & Pull animation:
  /// 1. Book lifts and moves to center
  /// 2. Rotates in 3D from spine to open front cover
  /// 3. First page previews and expands to fill screen
  Widget _buildPullOverlay(BuildContext context, PlixDocument doc) {
    final size = MediaQuery.of(context).size;
    final t = _animController.value;

    final startX = _animStartOffset.dx;
    final startY = _animStartOffset.dy;
    final endX = (size.width - 240) / 2;
    final endY = size.height * 0.28;

    // Lift curve
    final liftProgress = (math.sin(t * math.pi) * 24.0);

    final currentX = Tween<double>(begin: startX, end: endX)
        .transform(CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.6, curve: Curves.easeInOutCubic)).value);
    final currentY = Tween<double>(begin: startY, end: endY)
        .transform(CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.6, curve: Curves.easeInOutCubic)).value) - liftProgress;

    // 3D rotation from spine (-90 deg) to front (0 deg)
    final rotateProgress = CurvedAnimation(parent: _animController, curve: const Interval(0.1, 0.5, curve: Curves.easeInOutCubic)).value;
    final rotateY = (1.0 - rotateProgress) * (math.pi / 2);

    // Book scale
    final scale = Tween<double>(begin: 1.0, end: 1.45)
        .transform(CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic)).value);

    // First page expansion opacity & clip
    final pageExpandProgress = CurvedAnimation(parent: _animController, curve: const Interval(0.45, 1.0, curve: Curves.easeInOutCubic)).value;

    return Positioned.fill(
      child: Stack(
        children: [
          // Dim backdrop
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: Colors.black.withValues(alpha: 0.25 * CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.5)).value),
              ),
            ),
          ),

          // 3D Rotating & Dropping Book
          if (pageExpandProgress < 0.95)
            Positioned(
              left: currentX,
              top: currentY,
              child: Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002) // Perspective
                  ..rotateY(rotateY)
                  ..scale(scale, scale, 1.0),
                child: Container(
                  width: 170,
                  height: 230,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE56A5E),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(4, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${doc.pages} pages',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Icon(PhosphorIconsRegular.fileText, color: Colors.white, size: 20),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.title,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${doc.mb} MB · 1 class',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // First Page Preview expanding to full screen (realistic math notes)
          if (pageExpandProgress > 0.1)
            Positioned(
              left: Tween<double>(begin: endX - 10, end: 0.0).transform(pageExpandProgress),
              top: Tween<double>(begin: endY - 20, end: 0.0).transform(pageExpandProgress),
              right: Tween<double>(begin: size.width - (endX + 220), end: 0.0).transform(pageExpandProgress),
              bottom: Tween<double>(begin: size.height - (endY + 310), end: 0.0).transform(pageExpandProgress),
              child: Opacity(
                opacity: pageExpandProgress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular((1.0 - pageExpandProgress) * 12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular((1.0 - pageExpandProgress) * 12),
                    child: const NotebookPageThumbnail(pageNumber: 1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
