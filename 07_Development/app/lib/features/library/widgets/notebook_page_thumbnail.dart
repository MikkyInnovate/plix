import 'package:flutter/material.dart';

/// A realistic student notebook page thumbnail with blue ruled lines,
/// red margin line, handwritten math equations, parabola curves, Venn diagram,
/// yellow highlighter marks, and red checkmarks.
/// Matches Image 2 (S12) and Image 3 (S13).
class NotebookPageThumbnail extends StatelessWidget {
  const NotebookPageThumbnail({
    super.key,
    required this.pageNumber,
    this.isSelected = false,
    this.onTap,
    this.title,
    this.subtitle,
  });

  final int pageNumber;
  final bool isSelected;
  final VoidCallback? onTap;
  final String? title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 140,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF9A4B9F)
                    : Colors.black.withValues(alpha: 0.12),
                width: isSelected ? 2.0 : 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? const Color(0xFF9A4B9F).withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: isSelected ? 6 : 3,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                // Ruled notebook lines (blue)
                CustomPaint(
                  size: const Size(double.infinity, 140),
                  painter: _NotebookRuledPainter(),
                ),

                // Red margin line on the left
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 0.8,
                    color: const Color(0xFFFF6B6B).withValues(alpha: 0.7),
                  ),
                ),

                // Specific page content (handwriting, diagrams, graphs, highlights)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                  child: _buildPageContent(pageNumber),
                ),

                // Selection checkmark or red teacher checkmark
                if (isSelected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF9A4B9F),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  )
                else if (pageNumber == 1 || pageNumber == 3 || pageNumber == 4)
                  // Red teacher checkmark in left margin
                  Positioned(
                    left: 2,
                    top: 36,
                    child: CustomPaint(
                      size: const Size(8, 10),
                      painter: _TeacherCheckmarkPainter(),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$pageNumber',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF757575),
          ),
        ),
      ],
    );
  }

  Widget _buildPageContent(int page) {
    if (title != null && title!.isNotEmpty) {
      return _buildDynamicPageContent(page, title!, subtitle);
    }
    switch (page) {
      case 1:
        return _buildPage1Content();
      case 2:
        return _buildPage2Content();
      case 3:
        return _buildPage3Content();
      case 4:
      default:
        return _buildPage4Content();
    }
  }

  Widget _buildDynamicPageContent(int page, String displayTitle, String? sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Highlight
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.85), // Yellow highlight
          child: Text(
            displayTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 5.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 3),
        if (sub != null && sub.isNotEmpty) ...[
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 4.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E3A8A),
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
        ],
        // Realistic student note line sketches
        for (int i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Container(
              height: 1.8,
              width: i == 3 ? 45 : (i == 1 ? 65 : 80),
              decoration: BoxDecoration(
                color: const Color(0xFF1E3A8A).withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        const Spacer(),
        Align(
          alignment: Alignment.bottomRight,
          child: Text(
            'p. $page',
            style: const TextStyle(
              fontSize: 4.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF757575),
            ),
          ),
        ),
      ],
    );
  }

  // Page 1: Limits & Continuity + Venn Diagram
  Widget _buildPage1Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Heading
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.8), // Yellow highlight
          child: const Text(
            'Limits and continuity',
            style: TextStyle(
              fontSize: 5.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'lim x→2 (x² - 4)/(x - 2) = 4\nwhere polynomial continuous in R\nTheorem 3.1: Continuity on [a,b]',
          style: TextStyle(
            fontSize: 4.5,
            color: Color(0xFF1E3A8A),
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        // Venn Diagram
        Center(
          child: CustomPaint(
            size: const Size(40, 22),
            painter: _VennDiagramPainter(),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.8),
          child: const Text(
            'Sets and Cardinality',
            style: TextStyle(
              fontSize: 5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 1),
        const Text(
          '|A ∪ B| = |A| + |B| - |A ∩ B|\nif A ∩ B = ∅ => disjoint\nLog_b(xy) = Log_b(x) + Log_b(y)',
          style: TextStyle(
            fontSize: 4.2,
            color: Color(0xFF1E3A8A),
            height: 1.2,
          ),
        ),
      ],
    );
  }

  // Page 2: Quadratic Curves + Parabola Graph
  Widget _buildPage2Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quadratic curves\ny = ax² + bx + c',
          style: TextStyle(
            fontSize: 5.2,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3666),
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        // Parabola plot
        Center(
          child: CustomPaint(
            size: const Size(48, 28),
            painter: _ParabolaGraphPainter(),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.85), // Yellow highlight
          child: const Text(
            'Vertex: (-b/2a, -Δ/4a)',
            style: TextStyle(
              fontSize: 4.8,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Δ = b² - 4ac > 0 (two roots)\nAxis of symmetry: x = -b/2a\ny-intercept: (0, c)',
          style: TextStyle(
            fontSize: 4.3,
            color: Color(0xFF1E3A8A),
            height: 1.2,
          ),
        ),
      ],
    );
  }

  // Page 3: Parabola Root Section + Formulas
  Widget _buildPage3Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Equations: root section\nax² + bx + c = 0',
          style: TextStyle(
            fontSize: 5.2,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3666),
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Center(
          child: CustomPaint(
            size: const Size(48, 28),
            painter: _ParabolaGraphPainter(),
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'x = [-b ± √(b² - 4ac)] / 2a',
          style: TextStyle(
            fontSize: 4.8,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3666),
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.8),
          child: const Text(
            'Sum: α + β = -b/a, Prod: αβ = c/a',
            style: TextStyle(
              fontSize: 4.3,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'k(x - α)(x - β) = 0\nDiscriminant tests',
          style: TextStyle(
            fontSize: 4.2,
            color: Color(0xFF1E3A8A),
            height: 1.2,
          ),
        ),
      ],
    );
  }

  // Page 4: Quadratic Integration
  Widget _buildPage4Content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quadratic integration\n∫(ax² + bx + c) dx',
          style: TextStyle(
            fontSize: 5.2,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F3666),
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Center(
          child: CustomPaint(
            size: const Size(48, 28),
            painter: _ParabolaGraphPainter(),
          ),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
          color: const Color(0xFFFFF59D).withValues(alpha: 0.8),
          child: const Text(
            '= (a/3)x³ + (b/2)x² + cx + C',
            style: TextStyle(
              fontSize: 4.6,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F3666),
              height: 1.1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Area between curve and x-axis:\nA = ∫[α to β] (ax² + bx + c) dx\n= |a|/6 · (β - α)³',
          style: TextStyle(
            fontSize: 4.3,
            color: Color(0xFF1E3A8A),
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

/// Painter for blue ruled notebook lines
class _NotebookRuledPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB0C4DE).withValues(alpha: 0.45)
      ..strokeWidth = 0.6;

    const lineGap = 9.0;
    for (double y = 14; y < size.height; y += lineGap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter for teacher red checkmark
class _TeacherCheckmarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE53935).withValues(alpha: 0.85)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height * 0.45);
    path.lineTo(size.width * 0.35, size.height);
    path.lineTo(size.width, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter for Venn diagram (two intersecting circles)
class _VennDiagramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final boxPaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = 0.6
      ..style = PaintingStyle.stroke;

    final circlePaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;

    // Enclosing rectangle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(2),
      ),
      boxPaint,
    );

    // Left and right circles
    final r = size.height * 0.36;
    final cy = size.height * 0.5;
    canvas.drawCircle(Offset(size.width * 0.40, cy), r, circlePaint);
    canvas.drawCircle(Offset(size.width * 0.60, cy), r, circlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Painter for Parabola graph on Cartesian axes
class _ParabolaGraphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = const Color(0xFF1E3A8A)
      ..strokeWidth = 0.6;

    final curvePaint = Paint()
      ..color = const Color(0xFF0F3666)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke;

    final cx = size.width * 0.5;
    final cy = size.height * 0.78;

    // X axis
    canvas.drawLine(Offset(size.width * 0.15, cy), Offset(size.width * 0.85, cy), axisPaint);
    // Y axis
    canvas.drawLine(Offset(cx, size.height * 0.1), Offset(cx, cy + 3), axisPaint);

    // Parabola curve: y = a*(x-cx)^2 + (cy - offset)
    final path = Path();
    final halfW = size.width * 0.28;
    for (double dx = -halfW; dx <= halfW; dx += 1.0) {
      final x = cx + dx;
      final y = cy - (size.height * 0.55 * (1 - (dx / halfW) * (dx / halfW)));
      if (dx == -halfW) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, curvePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
