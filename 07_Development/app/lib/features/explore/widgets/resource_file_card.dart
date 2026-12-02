import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/resource_file_type.dart';
import '../../../ui/plix_state.dart';

/// The honest face of a resource we can't draw a page of (Android has no QuickLook; video, audio, unknown files):
/// its type's icon, what it is and how big ("Word document · 13 KB"), and, when [onOpen] is given, "Open with…".
/// Never blank ruled paper, which reads as an empty document.
class ResourceFileCard extends StatelessWidget {
  const ResourceFileCard({super.key, required this.kind, this.bytes, this.onOpen, this.openLabel = 'Open with…', this.compact = false});

  final ResourceFileKind kind;
  final int? bytes;
  final VoidCallback? onOpen;
  final String openLabel;

  /// A thumbnail: the icon only.
  final bool compact;

  static IconData iconFor(ResourceFileKind k) => switch (k) {
        ResourceFileKind.pdf => PhosphorIconsRegular.filePdf,
        ResourceFileKind.word || ResourceFileKind.wordLegacy => PhosphorIconsRegular.fileDoc,
        ResourceFileKind.slides || ResourceFileKind.slidesLegacy => PhosphorIconsRegular.filePpt,
        ResourceFileKind.sheet || ResourceFileKind.sheetLegacy => PhosphorIconsRegular.fileXls,
        ResourceFileKind.jpeg || ResourceFileKind.png || ResourceFileKind.gif => PhosphorIconsRegular.fileImage,
        ResourceFileKind.video => PhosphorIconsRegular.fileVideo,
        ResourceFileKind.audio => PhosphorIconsRegular.fileAudio,
        ResourceFileKind.unknown => PhosphorIconsRegular.file,
      };

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final b = bytes;
    final line = [kind.label, if (b != null && b > 0) ResourceFileType.size(b)].join(' · ');
    if (compact) {
      return ColoredBox(
        color: px.surface,
        child: Center(child: Icon(iconFor(kind), size: PlixIcon.md, color: px.inkMuted, semanticLabel: kind.label)),
      );
    }
    return ColoredBox(
      color: px.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(PlixSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(iconFor(kind), size: PlixSpace.s11, color: px.ink),
              const SizedBox(height: PlixSpace.s4),
              Text(line, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              if (onOpen != null) ...[
                const SizedBox(height: PlixSpace.s6),
                PlixQuietButton(icon: PhosphorIconsRegular.arrowSquareOut, label: openLabel, onTap: onOpen!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
