// Hand-written. Empty and error states (component.empty-state, component.error-state in tokens.json, CR-12).
// Spot art + one line + at most 2 actions. Hero (first run, tab roots) uses headlineMedium with 240 dp art;
// compact (inside tabs and lists) uses titleLarge with 160 dp art. Say what will live here; never blame.
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

class PlixEmptyState extends StatelessWidget {
  const PlixEmptyState({
    super.key,
    required this.art,
    required this.headline,
    this.body,
    this.actions = const <Widget>[],
    this.compact = false,
  });

  /// 05b id, e.g. 's10-empty-library', 's14-empty-saved', 's31-no-results', 's32-download-failed'.
  final String art;

  /// voice-and-tone 4.4 verbatim, e.g. "Scan your first class."
  final String headline;

  /// Optional second line, e.g. "Each subject stays one document."
  final String? body;

  /// At most 2 buttons: the one that fills the screen, plus an alternative.
  final List<Widget> actions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    assert(actions.length <= PlixC.emptyStateMaxActions, 'PlixEmptyState: at most ${PlixC.emptyStateMaxActions} actions.');
    final px = PlixTheme.of(context);
    final TextStyle head = (compact ? PlixType.titleLarge : PlixType.headlineMedium).copyWith(color: px.ink);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PlixC.emptyStateMaxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixC.emptyStatePaddingX, vertical: PlixC.emptyStatePaddingY),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              plixArt(context, art, size: compact ? PlixC.emptyStateArtSizeCompact : PlixC.emptyStateArtSize),
              const SizedBox(height: PlixC.emptyStateGap),
              Semantics(header: true, child: Text(headline, style: head, textAlign: TextAlign.center)),
              if (body != null) ...[
                const SizedBox(height: PlixC.emptyStateGap / 2),
                Text(body!, style: PlixType.bodyLarge.copyWith(color: px.inkMuted), textAlign: TextAlign.center),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: PlixC.emptyStateGap),
                Wrap(spacing: PlixC.emptyStateActionsGap, runSpacing: PlixC.emptyStateActionsGap, alignment: WrapAlignment.center, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline error in place of the thing that failed: icon + words + Retry.
class PlixInlineError extends StatelessWidget {
  const PlixInlineError({super.key, required this.message, this.onRetry, this.retryLabel = 'Retry'});

  /// voice-and-tone 4.6, e.g. "Download stopped at 40%. Retry?"
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          plixGlyph(PlixIcons.alert, cs.error, size: PlixC.errorStateIconSize),
          const SizedBox(width: PlixC.errorStateGap),
          Expanded(child: Text(message, style: PlixType.bodyMedium.copyWith(color: px.ink))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}
