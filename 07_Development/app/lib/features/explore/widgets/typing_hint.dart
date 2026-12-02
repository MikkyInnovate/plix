import 'dart:async';

import 'package:flutter/widgets.dart';

/// The search placeholder types out what the bar can do, one example at a time (Mikky, 2026-12-01: "the content in that
/// search bar can be typing"). Types, holds, erases, next. Stops while the field has focus or text, and under reduce
/// motion shows the first line still.
class TypingHint extends StatefulWidget {
  const TypingHint({super.key, required this.lines, required this.builder, this.paused = false});

  final List<String> lines;
  final bool paused;
  final Widget Function(BuildContext context, String hint) builder;

  @override
  State<TypingHint> createState() => _TypingHintState();
}

class _TypingHintState extends State<TypingHint> {
  Timer? _timer;
  int _line = 0;
  int _chars = 0;
  bool _erasing = false;

  @override
  void initState() {
    super.initState();
    _chars = widget.lines.first.length; // first paint shows a whole line, never an empty bar
    _schedule(const Duration(milliseconds: 2200));
  }

  @override
  void didUpdateWidget(TypingHint old) {
    super.didUpdateWidget(old);
    if (old.paused != widget.paused) {
      _timer?.cancel();
      if (!widget.paused) _schedule(const Duration(milliseconds: 1200));
    }
  }

  void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, _tick);
  }

  void _tick() {
    if (!mounted || widget.paused || widget.lines.isEmpty) return;
    // Off screen (another tab, which turns TickerMode off): no frames for nobody; look again in a second.
    if (!TickerMode.of(context)) return _schedule(const Duration(seconds: 1));
    final text = widget.lines[_line % widget.lines.length];
    setState(() {
      if (_erasing) {
        _chars -= 2;
        if (_chars <= 0) {
          _chars = 0;
          _erasing = false;
          _line = (_line + 1) % widget.lines.length;
        }
      } else {
        _chars++;
      }
    });
    if (!_erasing && _chars >= text.length) {
      _erasing = true;
      _schedule(const Duration(milliseconds: 1900)); // hold the finished line
    } else if (_erasing) {
      _schedule(const Duration(milliseconds: 22));
    } else {
      _schedule(Duration(milliseconds: _chars == 0 ? 300 : 55));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final text = widget.lines[_line];
    final shown = reduce || widget.paused ? widget.lines.first : text.substring(0, _chars.clamp(0, text.length));
    return widget.builder(context, shown);
  }
}
