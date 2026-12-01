import 'package:flutter/widgets.dart';

/// Centred text that wraps evenly (CSS `text-wrap: balance`): the narrowest width that keeps the same number of lines,
/// so no word is left alone on the last line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style, this.textAlign = TextAlign.center});

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);
    return LayoutBuilder(builder: (context, c) {
      final max = c.maxWidth;
      if (!max.isFinite) return Text(text, style: style, textAlign: textAlign);
      int lines(double w) {
        final p = TextPainter(text: TextSpan(text: text, style: style), textDirection: dir, textScaler: scaler)..layout(maxWidth: w);
        final n = p.computeLineMetrics().length;
        p.dispose();
        return n;
      }

      final want = lines(max);
      double lo = max / 2, hi = max;
      if (want <= 1) return Text(text, style: style, textAlign: textAlign);
      for (var i = 0; i < 12; i++) {
        final mid = (lo + hi) / 2;
        if (lines(mid) > want) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return Center(child: SizedBox(width: hi.ceilToDouble(), child: Text(text, style: style, textAlign: textAlign)));
    });
  }
}
