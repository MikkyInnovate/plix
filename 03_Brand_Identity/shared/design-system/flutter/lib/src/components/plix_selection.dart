// Hand-written. Checkbox, radio and switch rows (component.checkbox, component.radio, component.switch in
// tokens.json; CR-09, CR-10). Every row is 48 dp or taller and the whole row is the target.
// Checked = primary fill + border + white tick. Radios are round so single select never looks like a checkbox.
// The switch is a Tag-cornered track with a Tag-shaped thumb that grows when on.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

Widget _helperLine(BuildContext context, {String? helper, String? errorText}) {
  final cs = Theme.of(context).colorScheme;
  final px = PlixTheme.of(context);
  if (errorText != null) {
    return Padding(
      padding: const EdgeInsets.only(top: PlixSpace.s1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          plixGlyph(PlixIcons.alert, cs.error, size: PlixIcon.sm),
          const SizedBox(width: PlixSpace.s2),
          Expanded(child: Text(errorText, style: PlixType.bodySmall.copyWith(color: cs.error))),
        ],
      ),
    );
  }
  if (helper != null) {
    return Padding(
      padding: const EdgeInsets.only(top: PlixSpace.s1),
      child: Text(helper, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
    );
  }
  return const SizedBox.shrink();
}

/// A checkbox with its label, e.g. S40 "I made this, or I have the right to share it."
class PlixCheckboxRow extends StatelessWidget {
  const PlixCheckboxRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.helper,
    this.errorText,
    this.flush = false,
  });

  final String label;
  final bool value;

  /// Inside an already-padded sheet or form: the box lines up with the fields' left edge (no screen inset, no target gutter).
  final bool flush;

  /// Null disables the row (38% content).
  final ValueChanged<bool>? onChanged;
  final String? helper;

  /// Say what to do, e.g. "Tick this to publish." Shown with the alert icon.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final bool enabled = onChanged != null;
    return MergeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : PlixOpacity.disabledContent,
        child: InkWell(
          onTap: enabled ? () {
            HapticFeedback.selectionClick(); // a tick on every toggle (Mikky, 2026-11-30)
            onChanged!(!value);
          } : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PlixC.checkboxTouchTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: flush ? 0 : PlixSpace.insetScreen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (flush) ...[
                    // the box itself on the edge: a box-wide slot whose 48 dp target overflows it (no negative gap)
                    SizedBox(
                      width: PlixC.checkboxSize,
                      height: PlixC.checkboxTouchTarget,
                      child: OverflowBox(
                        maxWidth: PlixC.checkboxTouchTarget,
                        maxHeight: PlixC.checkboxTouchTarget,
                        child: Checkbox(value: value, isError: errorText != null, onChanged: enabled ? (v) => onChanged!(v ?? false) : null),
                      ),
                    ),
                    const SizedBox(width: PlixC.checkboxRowGap),
                  ] else ...[
                    Checkbox(value: value, isError: errorText != null, onChanged: enabled ? (v) => onChanged!(v ?? false) : null),
                    const SizedBox(width: PlixC.checkboxRowGap - PlixSpace.s4),
                  ],
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: PlixSpace.s5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                          _helperLine(context, helper: helper, errorText: errorText),
                        ],
                      ),
                    ),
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

/// A radio with its label, e.g. S34 report reasons or S21 "New document".
class PlixRadioRow<T> extends StatelessWidget {
  const PlixRadioRow({
    super.key,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.helper,
    this.flush = false,
  });

  /// Inside an already-padded sheet: the circle lines up with the content's left edge (no screen inset, no target gutter).
  final bool flush;

  final String label;
  final T value;
  final T? groupValue;

  /// Null disables the row.
  final ValueChanged<T>? onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final bool enabled = onChanged != null;
    return MergeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : PlixOpacity.disabledContent,
        child: InkWell(
          onTap: enabled ? () => onChanged!(value) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PlixC.radioTouchTarget),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: flush ? 0 : PlixSpace.insetScreen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (flush) ...[
                    SizedBox(
                      width: PlixC.radioSize,
                      height: PlixC.radioTouchTarget,
                      child: OverflowBox(
                        maxWidth: PlixC.radioTouchTarget,
                        maxHeight: PlixC.radioTouchTarget,
                        child: Radio<T>(value: value, groupValue: groupValue, onChanged: enabled ? (T? v) { if (v != null) onChanged!(v); } : null),
                      ),
                    ),
                    const SizedBox(width: PlixC.radioRowGap),
                  ] else ...[
                    Radio<T>(value: value, groupValue: groupValue, onChanged: enabled ? (T? v) { if (v != null) onChanged!(v); } : null),
                    const SizedBox(width: PlixC.radioRowGap - PlixSpace.s4),
                  ],
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: PlixSpace.s5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                          _helperLine(context, helper: helper),
                        ],
                      ),
                    ),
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

/// The Plix switch: 52 x 32 Tag-cornered track. Off = a 16 dp field-border thumb on surface-container-high with
/// a 2 dp field-border outline. On = a 24 dp white thumb with a primary tick on the primary track.
class PlixSwitch extends StatelessWidget {
  const PlixSwitch({super.key, required this.value, required this.onChanged, this.semanticLabel});

  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;

  /// TalkBack label when the switch stands alone (a [PlixSwitchRow] supplies its own).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final PlixMotionSpec spec = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    final bool enabled = onChanged != null;
    final double thumb = value ? PlixC.switchOnThumbSize : PlixC.switchOffThumbSize;
    // The border sits inside the track in both states (primary when on), so the gap round the thumb is even.
    final double inset = (PlixC.switchTrackHeight - 2 * PlixC.switchOffBorderWidth - thumb) / 2;
    final Widget track = AnimatedContainer(
      duration: spec.duration,
      curve: spec.curve,
      width: PlixC.switchTrackWidth,
      height: PlixC.switchTrackHeight,
      padding: EdgeInsets.symmetric(horizontal: inset),
      decoration: BoxDecoration(
        color: value ? cs.primary : px.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(PlixC.switchTrackRadius),
        border: Border.all(color: value ? cs.primary : px.fieldBorder, width: PlixC.switchOffBorderWidth),
      ),
      child: AnimatedAlign(
        duration: spec.duration,
        curve: spec.curve,
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: AnimatedContainer(
          duration: spec.duration,
          curve: spec.curve,
          width: thumb,
          height: thumb,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: value ? cs.onPrimary : px.fieldBorder,
            borderRadius: BorderRadius.circular(value ? PlixC.switchOnThumbRadius : PlixC.switchOffThumbRadius),
          ),
          child: value ? plixGlyph(PlixIcons.tick, cs.primary, size: PlixC.switchOnIconSize) : null,
        ),
      ),
    );
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      child: Opacity(
        opacity: enabled ? 1 : PlixOpacity.disabledContent,
        child: InkWell(
          onTap: enabled ? () {
            HapticFeedback.selectionClick(); // a tick on every toggle (Mikky, 2026-11-30)
            onChanged!(!value);
          } : null,
          borderRadius: BorderRadius.circular(PlixC.switchTrackRadius),
          child: SizedBox(
            width: PlixC.switchTrackWidth,
            height: PlixC.switchTouchTarget,
            child: Center(child: track),
          ),
        ),
      ),
    );
  }
}

/// A settings line with a switch: the whole row toggles (S62 Wi-Fi-only backup, Text mode as default).
class PlixSwitchRow extends StatelessWidget {
  const PlixSwitchRow({super.key, required this.label, required this.value, required this.onChanged, this.helper});

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final bool enabled = onChanged != null;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () {
            HapticFeedback.selectionClick(); // a tick on every toggle (Mikky, 2026-11-30)
            onChanged!(!value);
          } : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.settingsRowMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixC.settingsRowPaddingX, vertical: PlixC.settingsRowPaddingY),
            child: Row(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: enabled ? 1 : PlixOpacity.disabledContent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                        if (helper != null) Text(helper!, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: PlixC.settingsRowGap),
                PlixSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
