import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../data/models/models.dart';
import 'notebook_page_thumbnail.dart';

enum SpineBadgeType { none, dot, download }

/// Bookshelf with vertical standing spines, bookends, and realistic book-pull transition.
/// Matches Image 1 from prototype.
class BookshelfView extends StatefulWidget {
  const BookshelfView({
    super.key,
    required this.documents,
    required this.onOpenDocument,
    this.topHeader,
    this.bottomWidget,
    this.spineBadge = SpineBadgeType.none,
    this.customSpineTitle,
    this.customPageCount,
    this.emptyState,
  });

  final List<PlixDocument> documents;
  final void Function(PlixDocument doc) onOpenDocument;
  final Widget? topHeader;
  final Widget? bottomWidget;
  final SpineBadgeType spineBadge;
  final String? customSpineTitle;
  final int? customPageCount;
  final Widget? emptyState;

  @override
  State<BookshelfView> createState() => _BookshelfViewState();
}

class _BookshelfViewState extends State<BookshelfView> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  PlixDocument? _animatingDoc;
  Offset _animStartOffset = Offset.zero;

  static const List<Color> _spineColors = [
    Color(0xFFE56A5E), // Coral red (prototype default)
    Color(0xFF3B82F6), // Blue
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Purple
    Color(0xFFF59E0B), // Amber / Ochre
    Color(0xFFEC4899), // Pink
    Color(0xFF06B6D4), // Cyan
    Color(0xFF6366F1), // Indigo
  ];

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
    if (widget.documents.isEmpty) {
      if (widget.emptyState != null) {
        return widget.emptyState!;
      }
      return const SizedBox.shrink();
    }

    final docs = widget.documents;

    return Stack(
      children: [
        // The Shelf & Spines
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.topHeader != null) widget.topHeader!,

              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (int i = 0; i < docs.length; i++) ...[
                              Builder(
                                builder: (spineCtx) {
                                  final doc = docs[i];
                                  return GestureDetector(
                                    onTap: () {
                                      final renderBox = spineCtx.findRenderObject() as RenderBox?;
                                      final pos = renderBox?.localToGlobal(Offset.zero) ?? const Offset(24, 180);
                                      _triggerBookPull(doc, pos);
                                    },
                                    child: Opacity(
                                      opacity: _animatingDoc?.id == doc.id ? 0.0 : 1.0,
                                      child: _buildBookSpine(doc, index: i),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 8),
                            ],

                            // Bookend (L-shaped metal bracket)
                            _buildBookend(),
                          ],
                        ),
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

              if (widget.bottomWidget != null) widget.bottomWidget!,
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

  /// Vertical book spine matching prototype: colorful palette, rotated title, page count.
  Widget _buildBookSpine(PlixDocument doc, {int index = 0}) {
    final spineColor = _spineColors[index % _spineColors.length];
    final String title;
    if (widget.customSpineTitle != null) {
      title = widget.customSpineTitle!;
    } else if (doc.courseCode.isNotEmpty) {
      title = doc.courseCode.toUpperCase();
    } else {
      final match = RegExp(r'\b([A-Z]{2,4}\s*\d{2,4}[A-Z]?)\b', caseSensitive: false).firstMatch(doc.title);
      title = match != null
          ? match.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase()
          : doc.title.split(RegExp(r'[:\-–—\s]+')).take(2).join(' ').toUpperCase();
    }
    final pages = widget.customPageCount ?? doc.pages;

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
          // Top badge or dot
          if (widget.spineBadge == SpineBadgeType.dot)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                ),
              ),
            )
          else if (widget.spineBadge == SpineBadgeType.download)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Icon(
                PhosphorIconsRegular.trayArrowDown,
                color: Colors.white,
                size: 15,
              ),
            )
          else
            const SizedBox(height: 4),

          // Spine title: rotated
          Padding(
            padding: EdgeInsets.only(top: widget.spineBadge != SpineBadgeType.none ? 4 : 12),
            child: RotatedBox(
              quarterTurns: 1,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),

          // Bottom spine details: Page count
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '$pages',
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

  /// L-shaped bookend matching prototype
  Widget _buildBookend({bool isReversed = false}) {
    return SizedBox(
      height: 110,
      width: 32,
      child: Stack(
        children: [
          // Vertical bar
          Positioned(
            left: isReversed ? null : 0,
            right: isReversed ? 0 : null,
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
              decoration: BoxDecoration(
                color: const Color(0xFFBDBDBD),
                borderRadius: BorderRadius.horizontal(
                  left: isReversed ? const Radius.circular(3) : Radius.zero,
                  right: isReversed ? Radius.zero : const Radius.circular(3),
                ),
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

    final docIndex = widget.documents.indexWhere((d) => d.id == doc.id);
    final bookColor = docIndex >= 0 ? _spineColors[docIndex % _spineColors.length] : const Color(0xFFE56A5E);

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
                  ..scaleByDouble(scale, scale, 1.0, 1.0),
                child: Container(
                  width: 170,
                  height: 230,
                  decoration: BoxDecoration(
                    color: bookColor,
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
                    child: NotebookPageThumbnail(
                      pageNumber: 1,
                      title: doc.title,
                      subtitle: doc.courseCode,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
