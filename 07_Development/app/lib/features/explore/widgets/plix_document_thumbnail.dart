import 'package:flutter/material.dart';

/// A realistic document page thumbnail with paper texture, lines, and diagrams.
/// Used across Explore cards and search results (Image 1, 2, 3, 5).
class PlixDocumentThumbnail extends StatelessWidget {
  const PlixDocumentThumbnail({
    super.key,
    required this.type,
    this.width = 58,
    this.height = 74,
  });

  final String type;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isPastQuestion = type.toLowerCase().contains('question') || type.toLowerCase().contains('past');

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.black.withValues(alpha: 0.12), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: isPastQuestion ? _buildExamPaper() : _buildLectureNotes(),
    );
  }

  Widget _buildExamPaper() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: University title lines
          Center(
            child: Container(
              height: 2.5,
              width: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF222222),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: Container(
              height: 1.8,
              width: 22,
              decoration: BoxDecoration(
                color: const Color(0xFF666666),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Center(
            child: Container(
              height: 1.8,
              width: 26,
              decoration: BoxDecoration(
                color: const Color(0xFF666666),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
          const SizedBox(height: 3),
          // Horizontal divider
          Container(height: 0.7, color: const Color(0xFF222222)),
          const SizedBox(height: 3),
          // Numbered questions
          _buildQuestionLine('1.'),
          const SizedBox(height: 2),
          _buildSubQuestion(),
          const SizedBox(height: 3),
          _buildQuestionLine('2.'),
          const SizedBox(height: 3),
          _buildQuestionLine('3.'),
          const Spacer(),
          // Footer
          Align(
            alignment: Alignment.bottomRight,
            child: Container(height: 1.5, width: 12, color: const Color(0xFF888888)),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionLine(String num) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          num,
          style: const TextStyle(fontSize: 4.5, fontWeight: FontWeight.bold, color: Color(0xFF333333), height: 1),
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 1.5, decoration: BoxDecoration(color: const Color(0xFF444444), borderRadius: BorderRadius.circular(0.5))),
              const SizedBox(height: 1.5),
              Container(height: 1.2, width: 28, decoration: BoxDecoration(color: const Color(0xFF777777), borderRadius: BorderRadius.circular(0.5))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubQuestion() {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Row(
        children: [
          Container(height: 1.2, width: 20, decoration: BoxDecoration(color: const Color(0xFF777777), borderRadius: BorderRadius.circular(0.5))),
        ],
      ),
    );
  }

  Widget _buildLectureNotes() {
    return Stack(
      children: [
        // Lined paper lines
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(
            9,
            (index) => Container(
              height: 0.6,
              color: const Color(0xFFB0C4DE).withValues(alpha: 0.6),
            ),
          ),
        ),
        // Red left margin line
        Positioned(
          left: 10,
          top: 0,
          bottom: 0,
          child: Container(
            width: 0.8,
            color: const Color(0xFFFF6B6B).withValues(alpha: 0.65),
          ),
        ),
        // Handwriting text & diagram content
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 5, 4, 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title heading
              Container(
                height: 2.2,
                width: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F3666),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(height: 3),
              // Text lines
              Container(height: 1.4, width: 34, color: const Color(0xFF1E3A8A)),
              const SizedBox(height: 2),
              Container(height: 1.4, width: 26, color: const Color(0xFF1E3A8A)),
              const SizedBox(height: 3),
              // Small diagram (parabola / Venn diagram simulation)
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 12,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF1E3A8A), width: 0.8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Center(
                      child: Container(
                        width: 8,
                        height: 6,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.redAccent, width: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: 1.2, color: const Color(0xFF1E3A8A)),
                        const SizedBox(height: 2),
                        Container(height: 1.2, width: 14, color: const Color(0xFF1E3A8A)),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Bottom math formula
              Container(height: 1.4, width: 22, color: const Color(0xFF0F3666)),
            ],
          ),
        ),
      ],
    );
  }
}

