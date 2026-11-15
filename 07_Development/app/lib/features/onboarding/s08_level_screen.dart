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
                    'Interests',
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
                    height: 48,
                    width: 176,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F6),
                      borderRadius: BorderRadius.circular(24),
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1C1B1F) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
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
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF1C1B1F),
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
          SizedBox(
            width: 220,
            child: TextField(
              controller: _customController,
              autofocus: true,
              textAlign: TextAlign.start,
              style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'For example, HND 1',
                hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                filled: true,
                fillColor: px.cardBg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: px.hairline, width: 1.2),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: px.hairline, width: 1.2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: px.ink, width: 1.4),
                ),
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
  double _handleAngle = 0.0;
  double _dragStartY = 0.0;
  double _dragStartValue = 2.0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.selectedIndex.toDouble();
    _springController = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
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
    final startVal = _currentValue;
    final startAngle = _handleAngle;

    _springAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.easeOutBack),
    )..addListener(() {
        final t = _springAnim.value;
        setState(() {
          _currentValue = startVal + (target - startVal) * t;
          _handleAngle = startAngle * (1.0 - t);
        });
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
    // Step sensitivity: dragging downwards brings upper items down
    final deltaIndex = -dy / 60.0;
    final newValue = (_dragStartValue + deltaIndex).clamp(0.0, (widget.labels.length - 1).toDouble());

    // Knot rides inside the dial track alongside the drag
    // Moving finger down (dy > 0) moves the knot down (angle > 0)
    // Moving finger up (dy < 0) moves the knot up (angle < 0)
    final angle = (dy / 280.0 * 0.72).clamp(-0.55, 0.55);

    setState(() {
      _currentValue = newValue;
      _handleAngle = angle;
    });

    final rounded = newValue.round();
    if (rounded != widget.selectedIndex) {
      HapticFeedback.selectionClick();
      widget.onChanged(rounded);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    final vy = details.velocity.pixelsPerSecond.dy;
    final fling = (-vy / 650.0).clamp(-2.0, 2.0);
    final targetVal = (_currentValue + fling).round().clamp(0, widget.labels.length - 1);
    _animateTo(targetVal.toDouble());
    widget.onChanged(targetVal);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        // Dial geometry:
        // Expanded inverted C dial ')' that stretches toward the top toggle and bottom text
        // Apex is at (w - 42), where the knob sits on the right.
        final apexX = w - 42.0;
        final centerY = h * 0.48;
        // Larger radius (300dp) and wider stroke for an expansive, tactile dial
        const radius = 300.0;
        final centerX = apexX - radius;
        const strokeWidth = 52.0;

        return GestureDetector(
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            children: [
              // Arc track on the right (inverted C: ')')
              CustomPaint(
                size: Size(w, h),
                painter: _ArcTrackPainter(
                  centerX: centerX,
                  centerY: centerY,
                  radius: radius,
                  strokeWidth: strokeWidth,
                  color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F6),
                ),
              ),

              // Labels on the left of the dial with clear padding
              for (int i = 0; i < widget.labels.length; i++)
                _buildDialItem(i, centerX, centerY, radius, dark),

              // Draggable Handle / Knob moving inside the dial track
              _buildHandle(centerX, centerY, radius),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDialItem(int i, double cx, double cy, double r, bool dark) {
    final diff = i - _currentValue;
    // Step angle along the arc: 0.25 radians (~14.3 degrees) per item
    // Angle 0 is at the apex on the right. Negative angle is up, positive angle is down.
    final angle = diff * 0.25;

    // Track Y position at this angle
    final trackY = cy + r * math.sin(angle);

    // Padding between text and dial:
    // Inner edge of track at this angle (strokeWidth = 52 -> radius - 26)
    final innerX = cx + (r - 26.0) * math.cos(angle);
    // Clear 22dp padding between text and dial track
    final textRight = innerX - 22.0;
    const textWidth = 200.0;
    final left = textRight - textWidth;
    final top = trackY - 24.0;

    // Smooth Gaussian scale and opacity matching prototype dial.js:
    final d2 = diff * diff;
    final scale = (0.58 + 0.42 * math.exp(-1.4 * d2)).clamp(0.55, 1.05);
    final opacity = (1.0 - (diff.abs() * 0.26)).clamp(0.25, 1.0);
    final activeColor = dark ? Colors.white : const Color(0xFF1C1B1F);
    const inactiveColor = Color(0xFF8E8E93);
    final textColor = Color.lerp(inactiveColor, activeColor, (1.0 - diff.abs() * 1.5).clamp(0.0, 1.0))!;

    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onTap: () {
          final kick = (i - _currentValue).clamp(-1.0, 1.0) * 0.16;
          _handleAngle = kick;
          _animateTo(i.toDouble());
          widget.onChanged(i);
        },
        child: Container(
          width: textWidth,
          alignment: Alignment.centerRight,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: Text(
                widget.labels[i],
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: diff.abs() < 0.45 ? FontWeight.w800 : FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHandle(double cx, double cy, double r) {
    // Coordinates of the knob riding inside the curved dial track
    final hx = cx + r * math.cos(_handleAngle);
    final hy = cy + r * math.sin(_handleAngle);

    return Positioned(
      left: hx - 26,
      top: hy - 26,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF1C1B1F),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 8,
              offset: const Offset(0, 3),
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
    // Inverted C: ')' stretching towards the top toggle and bottom text
    // Sweep symmetrically from -0.92 to +0.92 radians (~52.7 deg each way, 105 deg total)
    canvas.drawArc(rect, -0.92, 1.84, false, paint);
  }

  @override
  bool shouldRepaint(covariant _ArcTrackPainter oldDelegate) =>
      oldDelegate.centerX != centerX ||
      oldDelegate.centerY != centerY ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color;
}

