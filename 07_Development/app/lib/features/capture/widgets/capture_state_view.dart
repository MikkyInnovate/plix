import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/plix_art.dart';
import '../../../ui/plix_state.dart';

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
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixSpace.s7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: PlixArt(art, width: PlixC.emptyStateArtSizeCompact, height: PlixC.emptyStateArtSizeCompact * 0.7)),
          const SizedBox(height: PlixSpace.s6),
          Semantics(
            header: true,
            child: Text(title, textAlign: TextAlign.center, style: PlixType.titleLarge.copyWith(color: px.ink)),
          ),
          if (text != null) ...[
            const SizedBox(height: PlixSpace.s3),
            Text(text!, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
          ],
          if (below != null) ...[const SizedBox(height: PlixSpace.s6), below!],
          const SizedBox(height: PlixSpace.s7),
          if (primaryLabel != null) PlixQuietButton(dark: true, expand: true, icon: primaryIcon, label: primaryLabel!, onTap: onPrimary),
          if (secondaryLabel != null) ...[
            const SizedBox(height: PlixSpace.s3),
            TextButton(
              onPressed: onSecondary,
              style: TextButton.styleFrom(foregroundColor: px.ink),
              child: Text(secondaryLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
