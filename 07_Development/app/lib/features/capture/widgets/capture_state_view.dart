import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// One S20 / S22 state: 05b spot art, a headline, one line, and at most two
/// actions (component.error-state: "say what happened, never blame").
class CaptureStateView extends StatelessWidget {
  const CaptureStateView({
    super.key,
    required this.art,
    required this.title,
    this.text,
    this.primaryLabel,
    this.onPrimary,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondary,
    this.below,
  });

  /// 05b id, e.g. 's20-camera-denied'. The -dark variant is picked automatically.
  final String art;
  final String title;
  final String? text;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final IconData? primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Extra content between the text and the buttons (the S22 password field).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: SvgPicture.asset(
                'assets/images/illustrations/$art${dark ? '-dark' : ''}.svg',
                width: 160,
                height: 160,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(title, textAlign: TextAlign.center, style: PlixType.titleLarge.copyWith(color: px.ink)),
          ),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(text!, textAlign: TextAlign.center, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
          ],
          if (below != null) ...[const SizedBox(height: 20), below!],
          const SizedBox(height: 28),
          if (primaryLabel != null)
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: onPrimary,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E1E1E),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF1E1E1E).withValues(alpha: 0.4),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (primaryIcon != null) ...[Icon(primaryIcon, size: 20), const SizedBox(width: 8)],
                    Text(primaryLabel!, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                  ],
                ),
              ),
            ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(foregroundColor: px.ink),
                child: Text(secondaryLabel!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
