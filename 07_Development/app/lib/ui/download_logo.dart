import 'package:flutter/widgets.dart';

import 'liquid_logo.dart';

/// Loading with the Plix logo (Mikky, 2026-12-01: "this loading state, let's make it the Plix logo"): the symbol fills
/// with water up to the download's progress, the surface waving gently. Unknown progress (0) shows a little water
/// breathing near the bottom. The level glides to each new value instead of jumping. Reduce motion: flat water, no glide.
class DownloadLogo extends StatefulWidget {
  const DownloadLogo({super.key, required this.progress, this.size = 88});

  /// 0 to 1; 0 means "not known yet".
  final double progress;
  final double size;

  @override
  State<DownloadLogo> createState() => _DownloadLogoState();
}

class _DownloadLogoState extends State<DownloadLogo> with TickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  late final AnimationController _level = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  // unknown progress: the water rises and falls in a loop (Mikky, 2026-12-01: "it's not filling, fill it up")
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late Animation<double> _to = AlwaysStoppedAnimation(_target(widget.progress));

  static const double _unknown = 0.10; // a little water while the size isn't known

  double _target(double p) => p <= 0 ? _unknown : (0.08 + 0.92 * p.clamp(0.0, 1.0));

  @override
  void didUpdateWidget(DownloadLogo old) {
    super.didUpdateWidget(old);
    if (old.progress == widget.progress) return;
    final from = _to.value;
    _to = Tween(begin: from, end: _target(widget.progress)).animate(CurvedAnimation(parent: _level, curve: Curves.easeOutCubic));
    _level.forward(from: 0);
  }

  @override
  void dispose() {
    _wave.dispose();
    _level.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      return LiquidLogo(level: _target(widget.progress), phase: 0, still: true, size: widget.size);
    }
    return AnimatedBuilder(
      animation: Listenable.merge([_wave, _level, _idle]),
      builder: (context, _) {
        final level = widget.progress <= 0 ? 0.12 + 0.78 * Curves.easeInOut.transform(_idle.value) : _to.value;
        return LiquidLogo(level: level, phase: _wave.value, size: widget.size);
      },
    );
  }
}
