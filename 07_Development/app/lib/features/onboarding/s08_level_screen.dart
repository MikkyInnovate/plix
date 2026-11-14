import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S08 · What level are you?
/// The interactive circular arc dial (Level vs Part) with "Mine's different" fallback.
class S08LevelScreen extends StatefulWidget {
  const S08LevelScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S08LevelScreen> createState() => _S08LevelScreenState();
}

class _S08LevelScreenState extends State<S08LevelScreen> {
  String _scheme = 'part'; // 'level' | 'part'
  int _selectedIndex = 2; // Default to middle index (Part 3 / 300)
  bool _isCustom = false;
  final TextEditingController _customController = TextEditingController();

  static const List<String> _parts = ['Part 1', 'Part 2', 'Part 3', 'Part 4', 'Part 5', '6+'];
  static const List<String> _levels = ['100', '200', '300', '400', '500', '600+'];

  List<String> get _currentLabels => _scheme == 'part' ? _parts : _levels;

  @override
  void initState() {
    super.initState();
    final saved = widget.session.chosenLevel;
    if (saved.startsWith('Part ')) {
      _scheme = 'part';
      final idx = _parts.indexOf(saved);
      _selectedIndex = idx != -1 ? idx : 2;
    } else if (saved.endsWith('00') || saved.endsWith('00+')) {
      _scheme = 'level';
      final idx = _levels.indexOf(saved);
      _selectedIndex = idx != -1 ? idx : 2;
    } else if (saved.isNotEmpty) {
      _isCustom = true;
      _customController.text = saved;
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _onSave() {
    String value;
    if (_isCustom) {
      value = _customController.text.trim();
      if (value.isEmpty) value = 'Part 3';
    } else {
      value = _currentLabels[_selectedIndex];
    }

    widget.session.setChosenLevel(value);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Level',
                    style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What level are you?',
                    style: PlixType.headlineLarge.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Drag to yours. We’ll show its notes first.',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 16),

                  // Segmented Switch [ Level | Part ]
                  Container(
                    height: 40,
                    width: 140,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: px.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        _buildSegmentOption('Level', 'level', px),
                        _buildSegmentOption('Part', 'part', px),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Main Stage: Dial or Custom Input
            Expanded(
              child: _isCustom
                  ? _buildCustomInput(px)
                  : _ArcDialStage(
                      labels: _currentLabels,
                      selectedIndex: _selectedIndex,
                      onChanged: (idx) {
                        if (idx != _selectedIndex) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedIndex = idx);
                        }
                      },
                    ),
            ),

            // Bottom Bar: "Mine's different" & "Save" button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() => _isCustom = !_isCustom);
                    },
                    child: Text(
                      _isCustom ? 'Use the dial' : 'Mine’s different',
                      style: TextStyle(
                        color: px.inkMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: px.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentOption(String title, String value, PlixThemeData px) {
    final isSelected = _scheme == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_scheme != value) {
            HapticFeedback.lightImpact();
            setState(() => _scheme = value);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? px.cardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(17),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? px.ink : px.inkMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomInput(PlixThemeData px) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your level',
            style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Container(
            height: 54,
            decoration: BoxDecoration(
              color: px.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: px.hairline, width: 1.2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            child: TextField(
              controller: _customController,
              autofocus: true,
              style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                hintText: 'For example, HND 1',
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The circular arc dial widget
class _ArcDialStage extends StatefulWidget {
  const _ArcDialStage({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  State<_ArcDialStage> createState() => _ArcDialStageState();
}

class _ArcDialStageState extends State<_ArcDialStage> with SingleTickerProviderStateMixin {
  late AnimationController _springController;
  late Animation<double> _springAnim;
  double _currentValue = 2.0;
  double _dragStartY = 0.0;
  double _dragStartValue = 2.0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.selectedIndex.toDouble();
    _springController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  }

  @override
  void didUpdateWidget(_ArcDialStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex && !_springController.isAnimating) {
      _animateTo(widget.selectedIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _springAnim = Tween<double>(begin: _currentValue, end: target).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeOutBack),
    )..addListener(() {
        setState(() => _currentValue = _springAnim.value);
      });
    _springController.forward(from: 0);
  }

  void _onPanStart(DragStartDetails details) {
    _springController.stop();
    _dragStartY = details.localPosition.dy;
    _dragStartValue = _currentValue;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final dy = details.localPosition.dy - _dragStartY;
    // Step sensitivity: ~50 pixels per item
    final deltaIndex = dy / 55.0;
    final newValue = (_dragStartValue + deltaIndex).clamp(0.0, (widget.labels.length - 1).toDouble());
    setState(() => _currentValue = newValue);

    final rounded = newValue.round();
    if (rounded != widget.selectedIndex) {
      widget.onChanged(rounded);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    final target = _currentValue.round().toDouble();
    _animateTo(target);
    widget.onChanged(target.toInt());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Arc geometry: center is offset to the right
        // The arc sweeps near the right edge
        final centerX = w + 40;
        final centerY = h * 0.52;
        final radius = w * 0.72;

        return GestureDetector(
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            children: [
              // Arc track
              CustomPaint(
                size: Size(w, h),
                painter: _ArcTrackPainter(
                  centerX: centerX,
                  centerY: centerY,
                  radius: radius,
                  strokeWidth: 62,
                  color: const Color(0xFFF2F2F6),
                ),
              ),

              // Labels positioned along the arc
              for (int i = 0; i < widget.labels.length; i++)
                _buildDialItem(i, centerX, centerY, radius),

              // Draggable Handle / Knob
              _buildHandle(centerX, centerY, radius),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDialItem(int i, double cx, double cy, double r) {
    final diff = i - _currentValue;
    // Angle along the arc: step is ~0.26 radians per item
    final angle = math.pi + (diff * 0.26);

    // Coordinate on arc (shifted slightly left of track for text readability)
    final x = cx + (r - 42) * math.cos(angle);
    final y = cy + (r - 42) * math.sin(angle);

    final isSelected = diff.abs() < 0.45;
    final scale = (1.0 - (diff.abs() * 0.16)).clamp(0.65, 1.25);
    final opacity = (1.0 - (diff.abs() * 0.28)).clamp(0.2, 1.0);

    return Positioned(
      left: x - 90,
      top: y - 22,
      child: GestureDetector(
        onTap: () {
          _animateTo(i.toDouble());
          widget.onChanged(i);
        },
        child: Container(
          width: 140,
          alignment: Alignment.centerRight,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: Text(
                widget.labels[i],
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: isSelected ? 30 : 17,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? const Color(0xFF1C1B1F) : const Color(0xFF7E7E86),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHandle(double cx, double cy, double r) {
    // Handle stays centered on the active point (or slides slightly during drag)
    const handleAngle = math.pi; // Home position in the middle
    final hx = cx + r * math.cos(handleAngle);
    final hy = cy + r * math.sin(handleAngle);

    return Positioned(
      left: hx - 26,
      top: hy - 26,
      child: Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: Color(0xFF1C1B1F),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(
          PhosphorIconsRegular.dotsSixVertical,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _ArcTrackPainter extends CustomPainter {
  const _ArcTrackPainter({
    required this.centerX,
    required this.centerY,
    required this.radius,
    required this.strokeWidth,
    required this.color,
  });

  final double centerX;
  final double centerY;
  final double radius;
  final double strokeWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: Offset(centerX, centerY), radius: radius);
    // Sweeps from ~-65 deg to +65 deg on the left of center
    canvas.drawArc(rect, math.pi - 1.05, 2.1, false, paint);
  }

  @override
  bool shouldRepaint(covariant _ArcTrackPainter oldDelegate) =>
      oldDelegate.centerX != centerX ||
      oldDelegate.centerY != centerY ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color;
}
