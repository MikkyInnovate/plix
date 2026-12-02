import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/plix_art.dart';

/// The Tag as the hero of Me and a public profile (`.px-profile`): the 128 Tag, the handle, university and the Contributor
/// mark, then real numbers between two hairlines. A number the app doesn't know isn't shown.
class TagHeader extends StatelessWidget {
  const TagHeader({
    super.key,
    required this.emoji,
    required this.colorId,
    required this.handle,
    this.university = '',
    this.contributor = false,
    this.stats = const [],
    this.action,
  });

  final String emoji;
  final String colorId;
  final String handle;
  final String university;
  final bool contributor;

  /// (value, label).
  final List<(String, String)> stats;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final rule = BorderSide(color: px.line);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: PlixSpace.s4),
          Center(child: PlixTagAvatar(emoji: emoji, color: PlixTagColors.byId(colorId), handle: handle, size: PlixC.profileHeaderAvatarSize)),
          const SizedBox(height: PlixSpace.s6),
          Semantics(
            header: true,
            child: Text(handle, textAlign: TextAlign.center, style: PlixType.headlineMedium.copyWith(color: px.ink)),
          ),
          if (university.isNotEmpty || contributor)
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s2),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: PlixSpace.s4,
                runSpacing: PlixSpace.s2,
                children: [
                  if (university.isNotEmpty) Text(university, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                  if (contributor)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const PlixArt('prf-contributor-mark', width: PlixIcon.lg, height: PlixIcon.lg),
                        const SizedBox(width: PlixSpace.s2),
                        Text('Contributor', style: PlixType.labelMedium.copyWith(color: px.ink)),
                      ],
                    ),
                ],
              ),
            ),
          if (action != null) Padding(padding: const EdgeInsets.only(top: PlixSpace.s4), child: Center(child: action)),
          if (stats.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: PlixSpace.s6),
              padding: const EdgeInsets.symmetric(vertical: PlixSpace.s6),
              decoration: BoxDecoration(border: Border(top: rule, bottom: rule)),
              child: LayoutBuilder(builder: (context, box) {
                // 2 or 3 to a row; four make two rows of two.
                final int per = stats.length == 3 ? 3 : 2;
                return Wrap(
                  runSpacing: PlixSpace.s6,
                  children: [
                    for (final (value, label) in stats)
                      SizedBox(
                        width: box.maxWidth / (stats.length == 1 ? 1 : per),
                        child: Semantics(
                          label: '$value $label',
                          excludeSemantics: true,
                          child: Column(
                            children: [
                              Text(value, style: PlixType.titleLarge.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
                              const SizedBox(height: PlixSpace.s1),
                              Text(label, textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ),
        ],
      ),
    );
  }
}
