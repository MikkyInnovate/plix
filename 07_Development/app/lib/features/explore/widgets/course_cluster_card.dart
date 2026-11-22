import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../data/models/models.dart';

/// Custom clipper that expands a circle from the top-right corner to fill the card.
class RadialFillClipper extends CustomClipper<Path> {
  const RadialFillClipper(this.progress);

  final double progress; // 0.0 to 1.0

  @override
  Path getClip(Size size) {
    final path = Path();
    if (progress <= 0.0) return path;
    if (progress >= 1.0) {
      path.addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(20),
      ));
      return path;
    }

    final maxRadius = math.sqrt(size.width * size.width + size.height * size.height) * 1.1;
    final radius = maxRadius * progress;

    // Origin: top-right corner (size.width, 0)
    final circlePath = Path()
      ..addOval(Rect.fromCircle(center: Offset(size.width, 0), radius: radius));

    final cardRRect = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(20),
      ));

    // Intersect the circle with the card bounds
    return Path.combine(PathOperation.intersect, circlePath, cardRRect);
  }

  @override
  bool shouldReclip(RadialFillClipper oldClipper) => oldClipper.progress != progress;
}

/// Course card in "Your courses" cluster with top-right radial fill animation.
class CourseClusterCard extends StatefulWidget {
  const CourseClusterCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.onTap,
    this.isTall = false,
    this.height,
  });

  final CourseClusterItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final bool isTall;
  final double? height;

  @override
  State<CourseClusterCard> createState() => _CourseClusterCardState();
}

class _CourseClusterCardState extends State<CourseClusterCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: widget.isSelected ? 1.0 : 0.0,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(CourseClusterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected != oldWidget.isSelected) {
      if (widget.isSelected) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            // 1. Base light surface card (unselected)
            _buildCardContent(
              isDark: false,
              backgroundColor: const Color(0xFFF6F6F6),
              borderColor: Colors.transparent,
              textColor: const Color(0xFF1A1A1A),
              subTextColor: const Color(0xFF5C5C5C),
              countColor: const Color(0xFF767676),
            ),

            // 2. Dark card animating radially from the top-right end
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                if (_animation.value <= 0.0) return const SizedBox.shrink();
                return ClipPath(
                  clipper: RadialFillClipper(_animation.value),
                  child: _buildCardContent(
                    isDark: true,
                    backgroundColor: const Color(0xFF1F1F1F),
                    borderColor: const Color(0xFFE0E0E0),
                    textColor: Colors.white,
                    subTextColor: const Color(0xFFCCCCCC),
                    countColor: const Color(0xFFAAAAAA),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardContent({
    required bool isDark,
    required Color backgroundColor,
    required Color borderColor,
    required Color textColor,
    required Color subTextColor,
    required Color countColor,
  }) {
    return Container(
      height: widget.height,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: isDark ? 1.5 : 0.8),
      ),
      child: widget.isTall ? _buildTallLayout(textColor, subTextColor, countColor) : _buildCompactLayout(textColor, subTextColor, countColor),
    );
  }

  Widget _buildTallLayout(Color textColor, Color subTextColor, Color countColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Center(
          child: SvgPicture.asset(
            widget.item.stickerAsset.isNotEmpty
                ? widget.item.stickerAsset
                : 'assets/images/illustrations/subjects/computer-science.svg',
            width: 82,
            height: 70,
            fit: BoxFit.contain,
            placeholderBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
        const Spacer(),
        Text(
          widget.item.code,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: textColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          widget.item.title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: subTextColor,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          widget.item.resourcesCount > 0
              ? '${widget.item.resourcesCount} resources'
              : 'Coming soon',
          style: TextStyle(
            fontSize: 13,
            color: countColor,
            fontWeight: widget.item.resourcesCount > 0 ? FontWeight.normal : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCompactLayout(Color textColor, Color subTextColor, Color countColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.item.code,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.item.title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: subTextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                widget.item.resourcesCount > 0
                    ? '${widget.item.resourcesCount} resources'
                    : 'Coming soon',
                style: TextStyle(
                  fontSize: 12,
                  color: countColor,
                  fontWeight: widget.item.resourcesCount > 0 ? FontWeight.normal : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        SvgPicture.asset(
          widget.item.stickerAsset.isNotEmpty
              ? widget.item.stickerAsset
              : 'assets/images/illustrations/subjects/computer-science.svg',
          width: 44,
          height: 44,
          fit: BoxFit.contain,
          placeholderBuilder: (_) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

