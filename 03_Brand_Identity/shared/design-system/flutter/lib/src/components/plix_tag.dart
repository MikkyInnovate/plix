// Hand-written. Tag avatar and Tag chip (component.tag-avatar, component.tag-chip in tokens.json).
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_hit_area.dart';

/// v0.2.9 (Mikky, 2026-12-01): big Tag emoji draw from a bundled vector emoji font.
///
/// Apple Color Emoji is a bitmap font (largest strike ~160 px), so a Tag emoji goes soft above ~53 pt on a 3x
/// iPhone (the 128 dp S60 / Tag maker hero is a 74 pt glyph). From [vectorFrom] pt a Tag emoji uses `PlixEmoji`:
/// Noto Color Emoji COLRv1, subset to the Tag picker's emoji (fonts/SOURCES.md, OFL 1.1). Below that the system
/// emoji stays (smaller, matches iOS). An emoji outside the subset falls back to the system font per glyph.
abstract final class PlixEmoji {
  static const String family = 'PlixEmoji';

  /// Glyph size from which Tag emoji draw in [family]: the 48 dp Tag avatar's emoji (48 x 0.58).
  static const double vectorFrom = 28.0;

  /// A Tag emoji's style at [size]: the vector font from [vectorFrom] pt (or when [vector]), else the system emoji.
  static TextStyle style(double size, {bool vector = false}) => vector || size >= vectorFrom
      ? TextStyle(fontFamily: family, package: PlixFont.package, fontSize: size, height: 1)
      : TextStyle(fontSize: size, height: 1);
}

/// A person's Tag as a sticker: their emoji on their Tag colour, corner 0.32 x size, leaning -8 deg.
/// From 48 dp it gets the white cut edge; from 64 dp the flat sticker shadow.
class PlixTagAvatar extends StatelessWidget {
  const PlixTagAvatar({
    super.key,
    required this.emoji,
    required this.color,
    required this.handle,
    this.size = 40,
    this.ring,
  });

  final String emoji;
  final PlixTagColor color;

  /// Used for the TalkBack label: "@ade, Butter Tag".
  final String handle;
  final double size;

  /// Optional selection ring colour (e.g. the selected Me tab uses ColorScheme.primary).
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final double radius = PlixRadius.tag(size);
    final double cut = size >= 64 ? 3 : (size >= 48 ? 2 : 0);
    Widget tile = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.bg,
        borderRadius: BorderRadius.circular(radius),
        border: cut > 0 ? Border.all(color: px.stickerCut, width: cut, strokeAlign: BorderSide.strokeAlignOutside) : null,
        boxShadow: size >= 64 ? px.stickerElevation : null,
      ),
      child: ExcludeSemantics(
        // the emoji is sized to its tile, so text scaling (iPhone type scale, Text Size) must not grow it past the tile
        child: Text(emoji, textScaler: TextScaler.noScaling, style: PlixEmoji.style(size * PlixC.tagAvatarEmojiRatio)),
      ),
    );
    if (ring != null) {
      tile = Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius + 4),
          border: Border.all(color: ring!, width: 2),
        ),
        child: tile,
      );
    }
    return Semantics(
      label: '$handle, ${color.id[0].toUpperCase()}${color.id.substring(1)} Tag',
      child: Transform.rotate(angle: PlixTilt.tagRadians, child: tile),
    );
  }
}

/// A Tag inline: emoji + @handle on the Tag colour. Stays level in rows; 48 dp touch target.
class PlixTagChip extends StatelessWidget {
  const PlixTagChip({super.key, required this.emoji, required this.handle, required this.color, this.onTap});

  final String emoji;
  final String handle;
  final PlixTagColor color;
  final VoidCallback? onTap;

  static const double height = 28;

  @override
  Widget build(BuildContext context) {
    final BorderRadius br = BorderRadius.circular(PlixRadius.tag(height));
    return Semantics(
      button: onTap != null,
      label: '$handle, ${color.id} Tag',
      // v0.2.3: the 28 dp chip sits in a 48 x 48 minimum hit area (component.hit-area); taps around it count too.
      child: PlixHitArea(
        onTap: onTap,
        child: Material(
          color: color.bg,
          borderRadius: br,
          child: InkWell(
            onTap: onTap,
            borderRadius: br,
            overlayColor: WidgetStatePropertyAll(color.on.withValues(alpha: PlixOpacity.pressed)),
            // minHeight, not a fixed height: a long handle wraps and the chip grows (craft pass v0.2.0).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: PlixSpace.s1 + 2, end: PlixSpace.s4, top: PlixSpace.s1, bottom: PlixSpace.s1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(child: Text(emoji, style: const TextStyle(fontSize: 16, height: 1))),
                    const SizedBox(width: PlixSpace.s2),
                    // Names never truncate (typography.md): a long handle wraps inside the chip, which grows taller.
                    Flexible(child: ExcludeSemantics(child: Text(handle, style: PlixType.labelMedium.copyWith(color: color.on)))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
