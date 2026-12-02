import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../ui/press_scale.dart';

/// Explore's way into study videos, under the search field: a quiet line, not another pill or card. It sits below the
/// search on purpose, as the second thing you can do there, and reads the clipboard only when tapped (iOS asks to allow
/// the paste), so it can't promise a title before then.
class WatchLinkButton extends StatelessWidget {
  const WatchLinkButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return PressScale(
      onTap: onTap,
      semanticLabel: 'Paste a YouTube link to watch it here',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixC.hitAreaMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.playCircle, size: PlixC.buttonIconSize, color: px.ink),
              const SizedBox(width: PlixSpace.s2),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Paste a YouTube link', style: PlixType.labelLarge.copyWith(color: px.ink)),
                      TextSpan(text: '  to watch it here', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
