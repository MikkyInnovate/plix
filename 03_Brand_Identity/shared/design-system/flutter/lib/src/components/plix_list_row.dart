// Hand-written. List row (component.list-row in tokens.json, CR-04) and the import row (component.import-row).
// One line (56) or two lines (72) as a MIN height: rows grow at 1.3x text, titles wrap, handles never truncate.
// Leading: a page thumbnail, a Tag avatar or a 24 dp icon in a 40 dp box. Trailing: meta, chevron, overflow,
// or the sync state as icon + words.
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_progress.dart';
import 'plix_support.dart';

/// Backup state on a Library row. Always shown as an icon + words.
enum PlixSyncState { synced, waiting, failed }

/// Leading page thumbnail for a row: the real first page ([child]) on a 40 dp paper tile.
class PlixRowThumb extends StatelessWidget {
  const PlixRowThumb({super.key, this.child});

  /// The rendered first page (Image / RawImage). Null shows the empty tile.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return SizedBox(
      width: PlixC.listRowThumbWidth,
      child: AspectRatio(
        aspectRatio: 1 / PlixC.cardThumbnailRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: px.surface,
            borderRadius: BorderRadius.circular(PlixC.listRowThumbRadius),
            border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(PlixC.listRowThumbRadius), child: child ?? const SizedBox.expand()),
        ),
      ),
    );
  }
}

/// Leading icon for a row: a 24 dp Hugeicons glyph centred in the 40 dp leading box.
class PlixRowIcon extends StatelessWidget {
  const PlixRowIcon({super.key, required this.icon, this.color});

  /// A `PlixIcons.*` value (Phosphor, icons.md §4).
  final IconData icon;

  /// Defaults to ink-muted (component.list-row.icon-color).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return SizedBox.square(dimension: PlixC.listRowLeadingSize, child: Center(child: plixGlyph(icon, color ?? px.inkMuted)));
  }
}

class PlixListRow extends StatelessWidget {
  const PlixListRow({
    super.key,
    required this.title,
    this.meta,
    this.leading,
    this.trailingText,
    this.chevron = false,
    this.overflow,
    this.sync,
    this.syncLabel,
    this.selected = false,
    this.onTap,
    this.onLongPress,
    this.divider = false,
  });

  final String title;

  /// Second line, e.g. "2.1 MB · 18 pages" (tabular).
  final String? meta;

  /// [PlixRowThumb], [PlixTagAvatar] (size 40) or [PlixRowIcon].
  final Widget? leading;

  /// Trailing meta, e.g. "Tue". Tabular.
  final String? trailingText;
  final bool chevron;

  /// Usually a [PlixOverflowMenu].
  final Widget? overflow;
  final PlixSyncState? sync;

  /// Overrides the default sync words. Defaults ("Backed up", "Waiting for Wi-Fi", "Couldn't back up") are
  /// assumed copy: not in the voice-and-tone deck yet.
  final String? syncLabel;

  /// Multi-select: primary container + a tick.
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// A 1 dp line under the row, inset to the text.
  final bool divider;

  static String defaultSyncLabel(PlixSyncState s) => switch (s) {
        PlixSyncState.synced => 'Backed up',
        PlixSyncState.waiting => 'Waiting for Wi-Fi',
        PlixSyncState.failed => "Couldn't back up",
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    // Selected (2026-11-08, Mikky n005): stays white with ink text; a 2 dp Orchid outline + check-circle Fill carry it.
    final Color fg = px.ink;
    final Color muted = px.inkMuted;

    Widget? syncWidget;
    if (sync != null) {
      final PlixSyncState s = sync!;
      final Color c = s == PlixSyncState.failed ? cs.error : muted;
      final IconData icon = switch (s) {
        PlixSyncState.synced => PlixIcons.tick,
        PlixSyncState.waiting => PlixIcons.clock,
        PlixSyncState.failed => PlixIcons.alert,
      };
      syncWidget = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          plixGlyph(icon, c, size: PlixC.listRowSyncIconSize),
          const SizedBox(width: PlixC.listRowTrailingGap),
          Text(syncLabel ?? defaultSyncLabel(s), style: PlixType.bodySmall.copyWith(color: c)),
        ],
      );
    }

    final Widget row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: meta != null ? PlixC.listRowTwoLineMinHeight : PlixC.listRowMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixC.listRowPaddingX, vertical: PlixC.listRowPaddingY),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: PlixC.listRowGap)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: fg)),
                  if (meta != null) Text(meta!, style: PlixType.bodySmall.copyWith(color: muted, fontFeatures: PlixType.tabular)),
                  if (syncWidget != null) ...[const SizedBox(height: PlixSpace.s1), syncWidget],
                ],
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: PlixC.listRowTrailingGap),
              Text(trailingText!, style: PlixType.bodySmall.copyWith(color: muted, fontFeatures: PlixType.tabular)),
            ],
            if (selected) ...[
              const SizedBox(width: PlixC.listRowTrailingGap),
              plixGlyph(PlixIcons.checkCircleFill, px.selectedBorder),
            ],
            if (chevron) ...[
              const SizedBox(width: PlixC.listRowTrailingGap),
              plixGlyph(PlixIcons.chev, muted),
            ],
            if (overflow != null) overflow!,
          ],
        ),
      ),
    );

    return Semantics(
      selected: selected,
      button: onTap != null,
      child: Material(
        color: px.surface,
        shape: selected ? RoundedRectangleBorder(side: BorderSide(color: px.selectedBorder, width: PlixC.listRowSelectedBorderWidth)) : null,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: divider
              ? DecoratedBox(
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: px.line, width: PlixC.cardBorderWidth))),
                  child: row,
                )
              : row,
        ),
      ),
    );
  }
}

/// A file being imported or a scan being saved (S12, S20, S22). In flight: a linear progress under the
/// name and Cancel. Failed: the S22 reason in error + Retry. Never the word "upload" in copy.
class PlixImportRow extends StatelessWidget {
  const PlixImportRow({
    super.key,
    required this.fileName,
    this.progress,
    this.sizeLabel,
    this.failedReason,
    this.onCancel,
    this.onRetry,
  });

  final String fileName;

  /// 0..1, or null while unknown (indeterminate).
  final double? progress;

  /// e.g. "1.2 of 2.1 MB" (tabular).
  final String? sizeLabel;

  /// The S22 line verbatim when it failed, e.g. "That file is over 50 MB. Try a smaller one."
  final String? failedReason;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool failed = failedReason != null;
    return Material(
      color: px.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixC.importRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixC.listRowPaddingX, vertical: PlixC.listRowPaddingY),
          child: Row(
            children: [
              PlixRowIcon(icon: PlixIcons.fileImport, color: failed ? cs.error : px.inkMuted),
              const SizedBox(width: PlixC.listRowGap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(fileName, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                    const SizedBox(height: PlixSpace.s2),
                    if (failed)
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            plixGlyph(PlixIcons.alert, cs.error, size: PlixIcon.sm),
                            const SizedBox(width: PlixSpace.s2),
                            Expanded(child: Text(failedReason!, style: PlixType.bodySmall.copyWith(color: cs.error))),
                          ],
                        ),
                      )
                    else
                      PlixLinearProgress(value: progress, valueLabel: sizeLabel, semanticLabel: 'Importing $fileName'),
                  ],
                ),
              ),
              const SizedBox(width: PlixC.listRowTrailingGap),
              if (failed)
                TextButton(onPressed: onRetry, child: const Text('Retry'))
              else
                IconButton(tooltip: 'Cancel', onPressed: onCancel, icon: plixGlyph(PlixIcons.close, px.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
