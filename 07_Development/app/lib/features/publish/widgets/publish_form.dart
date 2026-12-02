import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:plix_design_system/plix_design_system.dart';

// The S40 form pieces, drawn to the design's own components (UI_Screens/S40-publish, slice-1 s1.js and
// components.css): px-chip, px-check and the s1-note line. The fields themselves are the app's shared form field
// (lib/ui/plix_form_field.dart), so S40 reads like S05 and S06.

/// `.px-chip` in a single-choice group: 32 dp, 10 corners, the field fill with a line-strong hairline; picked = the same
/// fill with a 1.5 dp selected-border outline and the tick in front (n005, never a fill). A 48 dp target around it.
class PubChip extends StatelessWidget {
  const PubChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Opacity(
        opacity: onTap == null ? PlixOpacity.disabledContent : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Padding(
            // the chip is 32 tall; the row gap (8) plus this keeps a 48 dp target without moving anything
            padding: const EdgeInsets.symmetric(vertical: (PlixC.chipTouchTarget - PlixC.chipHeight - PlixSpace.s4) / 2),
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : PlixMotion.stateChange.duration,
              curve: PlixMotion.stateChange.curve,
              height: PlixC.chipHeight,
              padding: EdgeInsetsDirectional.only(start: selected ? PlixSpace.s4 : PlixC.chipPaddingX, end: PlixC.chipPaddingX),
              decoration: BoxDecoration(
                // the same fill as the fields (plixFieldDecoration), so the chips and boxes sit on the sheet alike
                color: Theme.of(context).brightness == Brightness.dark ? px.surfaceContainer : px.surface,
                borderRadius: BorderRadius.circular(PlixC.chipRadius),
                border: Border.all(
                  color: selected ? px.selectedBorder : px.lineStrong,
                  width: selected ? PlixC.chipSelectedBorderWidth : PlixC.chipRestBorderWidth,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(PlixIcons.tick, size: PlixC.chipIconSize, color: px.selectedBorder),
                    const SizedBox(width: PlixC.chipGap),
                  ],
                  Flexible(
                    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.labelMedium.copyWith(color: px.ink)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `.px-check` / radio: the 20 dp box sits on the content edge (in line with the fields), 12 to the label, body-large ink;
/// the whole row is the target and at least 48 tall.
class PubCheckRow extends StatelessWidget {
  const PubCheckRow({super.key, required this.label, required this.value, required this.onChanged, this.radio = false});

  final String label;
  final bool value;
  final bool radio;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final enabled = onChanged != null;
    final dur = MediaQuery.disableAnimationsOf(context) ? Duration.zero : PlixMotion.stateChange.duration;
    final curve = PlixMotion.stateChange.curve;
    final Widget box = radio
        ? AnimatedContainer(
            duration: dur,
            curve: curve,
            width: PlixC.radioSize,
            height: PlixC.radioSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: value ? primary : px.fieldBorder, width: PlixC.radioBorderWidth, strokeAlign: BorderSide.strokeAlignInside),
            ),
            child: AnimatedScale(
              scale: value ? 1 : 0,
              duration: dur,
              curve: curve,
              child: Container(width: PlixC.radioDot, height: PlixC.radioDot, decoration: BoxDecoration(shape: BoxShape.circle, color: primary)),
            ),
          )
        : AnimatedContainer(
            duration: dur,
            curve: curve,
            width: PlixC.checkboxSize,
            height: PlixC.checkboxSize,
            decoration: BoxDecoration(
              color: value ? primary : null,
              borderRadius: BorderRadius.circular(PlixC.checkboxRadius),
              border: Border.all(color: value ? primary : px.fieldBorder, width: PlixC.checkboxBorderWidth, strokeAlign: BorderSide.strokeAlignInside),
            ),
            child: AnimatedOpacity(
              opacity: value ? 1 : 0,
              duration: dur,
              child: Icon(PlixIcons.tick, size: PlixIcon.sm, color: onPrimary),
            ),
          );
    return Semantics(
      checked: radio ? null : value,
      selected: radio ? value : null,
      inMutuallyExclusiveGroup: radio ? true : null,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(radio ? true : !value) : null,
      child: Opacity(
        opacity: enabled ? 1 : PlixOpacity.disabledContent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onChanged!(radio ? true : !value);
                }
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PlixC.checkboxTouchTarget),
            child: Row(
              children: [
                box,
                const SizedBox(width: PlixC.checkboxRowGap),
                Expanded(child: Text(label, style: PlixType.bodyLarge.copyWith(color: px.ink))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `.s1-note`: a 20 dp muted icon, 8 to the text, body-small ink-muted.
class PubNote extends StatelessWidget {
  const PubNote(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: PlixSpace.s1),
          child: Icon(icon, size: PlixIcon.md, color: px.inkMuted),
        ),
        const SizedBox(width: PlixSpace.s4),
        Expanded(
          child: Padding(
            // centres a one-line note on the 20 dp icon (16 line + 2 + 2)
            padding: const EdgeInsets.only(top: PlixSpace.s2),
            child: Text(text, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
          ),
        ),
      ],
    );
  }
}
