// Hand-written. Tag sticker (component.tag-sticker in tokens.json). The Tag chip as a sticker for share cards,
// banners and S06: built at [scale] (not transformed, so text stays sharp), the 3 dp hero cut edge, the flat
// sticker shadow, leaning -8 deg. Never in app chrome: rows use the level PlixTagChip.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';
import 'plix_tag.dart';

class PlixTagSticker extends StatelessWidget {
  const PlixTagSticker({super.key, required this.emoji, required this.handle, required this.color, this.scale = PlixC.tagStickerScale});

  final String emoji;
  final String handle;
  final PlixTagColor color;

  /// Multiplies every Tag chip size evenly (component.tag-sticker.scale, default 2).
  final double scale;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final double h = PlixC.tagChipHeight * scale;
    return Semantics(
      label: '$handle, ${plixColourName(color.id)} Tag',
      excludeSemantics: true,
      child: Transform.rotate(
        angle: PlixTilt.tagRadians,
        child: Container(
          height: h,
          padding: EdgeInsetsDirectional.only(start: (PlixC.tagChipPaddingStart + PlixSpace.s1) * scale, end: PlixC.tagChipPaddingEnd * scale),
          decoration: BoxDecoration(
            color: color.bg,
            borderRadius: BorderRadius.circular(h * PlixC.tagStickerRadiusRatio),
            border: Border.all(color: px.stickerCut, width: PlixC.tagStickerCutWidth, strokeAlign: BorderSide.strokeAlignOutside),
            boxShadow: px.stickerElevation,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: PlixEmoji.style(PlixC.tagChipEmojiSize * scale)),
              SizedBox(width: PlixC.tagChipGap * scale),
              Text(
                handle,
                style: PlixType.labelMedium.copyWith(
                  color: color.on,
                  fontSize: PlixType.labelMedium.fontSize! * scale,
                  letterSpacing: (PlixType.labelMedium.letterSpacing ?? 0) * scale,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
