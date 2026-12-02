// Hand-written. Tag maker (component.tag-maker in tokens.json, CR-17). S06 create and edit.
// A live Tag preview (hero avatar, 128 dp), then an emoji grid (48 dp cells) and the 10 Tag colours.
// Selected emoji = fill + border. Selected colour = an ink ring with a surface gap + a tick in the Tag's
// text colour. Colour never carries the choice alone: TalkBack reads "Butter, selected".
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';
import 'plix_tag.dart';

class PlixTagMaker extends StatelessWidget {
  const PlixTagMaker({
    super.key,
    required this.emojis,
    required this.emoji,
    required this.color,
    required this.handle,
    required this.onEmojiChanged,
    required this.onColorChanged,
    this.emojiLabel = 'Emoji',
    this.colourLabel = 'Colour',
  });

  /// The emoji set offered (product decision; passed in, never hard-coded here).
  final List<String> emojis;
  final String emoji;
  final PlixTagColor color;

  /// For the live preview's label, e.g. "@tolu".
  final String handle;
  final ValueChanged<String> onEmojiChanged;
  final ValueChanged<PlixTagColor> onColorChanged;
  final String emojiLabel;
  final String colourLabel;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final TextStyle section = PlixType.titleSmall.copyWith(color: px.inkMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(PlixSpace.s8),
            child: Semantics(liveRegion: true, child: PlixTagAvatar(emoji: emoji, color: color, handle: handle, size: PlixC.tagMakerPreviewSize)),
          ),
        ),
        Semantics(header: true, child: Text(emojiLabel, style: section)),
        const SizedBox(height: PlixSpace.s4),
        Wrap(
          spacing: PlixC.tagMakerEmojiGap,
          runSpacing: PlixC.tagMakerEmojiGap,
          children: [
            for (final e in emojis)
              _EmojiCell(
                emoji: e,
                selected: e == emoji,
                onTap: () => onEmojiChanged(e),
                selectedBg: px.surface,
                selectedBorder: px.selectedBorder,
              ),
          ],
        ),
        const SizedBox(height: PlixSpace.s8),
        Semantics(header: true, child: Text(colourLabel, style: section)),
        const SizedBox(height: PlixSpace.s4),
        Wrap(
          spacing: PlixC.tagMakerSwatchGap,
          runSpacing: PlixC.tagMakerSwatchGap,
          children: [
            for (final c in PlixTagColors.all) // lint-ok: PlixTagColors.all is the generated Tag palette list, not a Material Colors literal
              _Swatch(color: c, selected: c.id == color.id, onTap: () => onColorChanged(c), ring: px.ink, gap: px.surface),
          ],
        ),
      ],
    );
  }
}

class _EmojiCell extends StatelessWidget {
  const _EmojiCell({required this.emoji, required this.selected, required this.onTap, required this.selectedBg, required this.selectedBorder});

  final String emoji;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedBg;
  final Color selectedBorder;

  @override
  Widget build(BuildContext context) {
    final BorderRadius br = BorderRadius.circular(PlixC.tagMakerEmojiRadius);
    return Semantics(
      button: true,
      selected: selected,
      label: emoji,
      excludeSemantics: true,
      child: Material(
        color: selected ? selectedBg : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: br,
          side: selected ? BorderSide(color: selectedBorder, width: PlixC.tagMakerEmojiSelectedBorderWidth) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: br,
          child: SizedBox.square(
            dimension: PlixC.tagMakerEmojiCell,
            // the picker shows the glyph the Tag hero wears (PlixEmoji), so the pick and the preview match
            child: Center(child: Text(emoji, style: PlixEmoji.style(PlixC.tagMakerEmojiSize, vector: true))),
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap, required this.ring, required this.gap});

  final PlixTagColor color;
  final bool selected;
  final VoidCallback onTap;
  final Color ring;
  final Color gap;

  @override
  Widget build(BuildContext context) {
    final String name = plixColourName(color.id);
    final BorderRadius outer = BorderRadius.circular(PlixRadius.tag(PlixC.tagMakerSwatchTarget));
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? '$name, selected' : name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: outer,
        child: Container(
          width: PlixC.tagMakerSwatchTarget,
          height: PlixC.tagMakerSwatchTarget,
          padding: const EdgeInsets.all(PlixC.tagMakerSwatchSelectedGapWidth),
          decoration: BoxDecoration(
            color: selected ? gap : Colors.transparent,
            borderRadius: outer,
            border: Border.all(color: selected ? ring : Colors.transparent, width: PlixC.tagMakerSwatchSelectedRingWidth),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.bg,
              borderRadius: BorderRadius.circular(PlixC.tagMakerSwatchSize * PlixC.tagMakerSwatchRadiusRatio),
            ),
            child: selected ? plixGlyph(PlixIcons.tick, color.on, size: PlixIcon.md) : null,
          ),
        ),
      ),
    );
  }
}
