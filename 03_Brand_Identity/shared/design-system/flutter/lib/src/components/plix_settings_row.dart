// Hand-written. Settings rows (component.settings-row in tokens.json, CR-05). S60 Me and S62 Settings.
// Section label, label with the value on the right, switch, chevron, or a destructive row
// (error colour + icon + words, never colour alone).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_selection.dart';
import 'plix_support.dart';

/// A section label above a group of settings rows, e.g. "App icon". A heading for screen readers.
class PlixSettingsSection extends StatelessWidget {
  const PlixSettingsSection({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          PlixC.settingsRowPaddingX, PlixC.settingsRowSectionPaddingTop, PlixC.settingsRowPaddingX, PlixC.settingsRowSectionPaddingBottom),
      child: Semantics(header: true, child: Text(label, style: PlixType.titleSmall.copyWith(color: px.inkMuted))),
    );
  }
}

class PlixSettingsRow extends StatelessWidget {
  const PlixSettingsRow({
    super.key,
    required this.label,
    this.helper,
    this.value,
    this.icon,
    this.switchValue,
    this.onSwitchChanged,
    this.chevron = false,
    this.destructive = false,
    this.onTap,
  });

  final String label;

  /// Second line under the label, bodySmall ink-muted.
  final String? helper;

  /// The current value on the right, e.g. "Anyone with Requests".
  final String? value;

  /// Optional leading `PlixIcons.*` value (Phosphor, icons.md §4).
  final IconData? icon;

  /// Set to show a [PlixSwitch]; the whole row toggles it.
  final bool? switchValue;
  final ValueChanged<bool>? onSwitchChanged;
  final bool chevron;

  /// Sign out, Delete account: error colour, and the label names what happens.
  final bool destructive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final Color fg = destructive ? cs.error : px.ink;
    final Color iconColor = destructive ? cs.error : px.inkMuted;
    final bool hasSwitch = switchValue != null;
    final VoidCallback? tap = hasSwitch
        ? (onSwitchChanged == null ? null : () {
                HapticFeedback.selectionClick();
                onSwitchChanged!(!switchValue!);
              })
        : onTap;
    return MergeSemantics(
      child: Material(
        color: px.surface,
        child: InkWell(
          onTap: tap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: PlixC.settingsRowMinHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixC.settingsRowPaddingX, vertical: PlixC.settingsRowPaddingY),
              child: Row(
                children: [
                  if (icon != null) ...[plixGlyph(icon!, iconColor), const SizedBox(width: PlixC.settingsRowGap)],
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: PlixType.bodyLarge.copyWith(color: fg)),
                        if (helper != null) Text(helper!, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ],
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: PlixC.settingsRowGap),
                    Flexible(
                      child: Text(value!, textAlign: TextAlign.end, style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                    ),
                  ],
                  if (hasSwitch) ...[
                    const SizedBox(width: PlixC.settingsRowGap),
                    PlixSwitch(value: switchValue!, onChanged: onSwitchChanged),
                  ],
                  if (chevron) ...[
                    const SizedBox(width: PlixC.listRowTrailingGap),
                    plixGlyph(PlixIcons.chev, px.inkMuted),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
