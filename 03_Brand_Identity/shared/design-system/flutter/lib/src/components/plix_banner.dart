// Hand-written. Banner and prompt card (component.banner, component.prompt-card in tokens.json, CR-11).
// Offline banner: thin, neutral, never red; it says what still works. Error banner: error container,
// icon + words + Retry. Prompt card: the sticker backing as ground, micro 05b art, one action, a dismiss.
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

/// The thin offline banner, shown under the app bar everywhere while offline.
class PlixOfflineBanner extends StatelessWidget {
  const PlixOfflineBanner({super.key, this.message = 'Offline: your documents and downloads still work.'});

  /// voice-and-tone 4.5 "Banner", verbatim by default.
  final String message;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: PlixC.bannerMinHeight),
        color: px.surfaceContainer,
        padding: const EdgeInsets.symmetric(horizontal: PlixC.bannerPaddingX, vertical: PlixC.bannerPaddingY),
        child: Row(
          children: [
            plixGlyph(PlixIcons.offline, px.inkMuted, size: PlixC.bannerIconSize),
            const SizedBox(width: PlixC.bannerGap),
            Expanded(child: Text(message, style: PlixType.bodyMedium.copyWith(color: px.ink))),
          ],
        ),
      ),
    );
  }
}

/// An inline error banner: what went wrong and what to do, then Retry.
class PlixErrorBanner extends StatelessWidget {
  const PlixErrorBanner({super.key, required this.message, this.onRetry, this.retryLabel = 'Retry'});

  /// voice-and-tone 4.6, e.g. "We couldn't do that. Try again."
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: PlixC.bannerMinHeight),
        decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(PlixC.bannerErrorRadius)),
        padding: const EdgeInsetsDirectional.only(start: PlixC.bannerPaddingX, end: PlixC.bannerGap, top: PlixC.bannerPaddingY, bottom: PlixC.bannerPaddingY),
        child: Row(
          children: [
            plixGlyph(PlixIcons.alert, cs.error, size: PlixC.bannerIconSize),
            const SizedBox(width: PlixC.bannerGap),
            Expanded(child: Text(message, style: PlixType.bodyMedium.copyWith(color: cs.onErrorContainer))),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: cs.onErrorContainer),
                child: Text(retryLabel),
              ),
          ],
        ),
      ),
    );
  }
}

/// A dismissible offer card: S10 back up, S30 finish your picks, S50 and S60 guest.
class PlixPromptCard extends StatelessWidget {
  const PlixPromptCard({
    super.key,
    this.art,
    this.leading,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.body,
    this.onDismiss,
  }) : assert((art == null) != (leading == null), 'PlixPromptCard takes art or leading, not both');

  /// 05b id, e.g. 's10-backup-offer', 's30-finish-picks', 's50-guest', 's60-guest-card'.
  final String? art;

  /// v0.2.9: in place of [art], a glyph for a system prompt that has no 05b drawing (e.g. S30's copied-video card,
  /// a play-circle). Drawn at its own size at the top of the art column, level with the title.
  final Widget? leading;

  /// From the copy deck, e.g. "Finish your picks to see better matches."
  final String title;
  final String? body;

  /// e.g. "Continue".
  final String actionLabel;
  final VoidCallback onAction;

  /// Shows the 48 dp dismiss (Cancel01) when set.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    return Semantics(
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: px.surfaceContainerLow, // v0.2.1: grey ground, only the action is Orchid
          borderRadius: BorderRadius.circular(PlixC.promptCardRadius),
        ),
        padding: const EdgeInsetsDirectional.only(start: PlixC.promptCardPadding, top: PlixC.promptCardPadding, bottom: PlixC.promptCardGap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (art != null)
              plixArt(context, art!, size: PlixC.promptCardArtSize)
            else
              ExcludeSemantics(child: leading),
            const SizedBox(width: PlixC.promptCardGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: PlixType.titleMedium.copyWith(color: px.ink)),
                  if (body != null) Text(body!, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: PlixC.promptCardGap / 3),
                    child: TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(foregroundColor: cs.primary, padding: const EdgeInsets.symmetric(horizontal: PlixC.buttonTextPaddingX)),
                      child: Text(actionLabel),
                    ),
                  ),
                ],
              ),
            ),
            if (onDismiss != null)
              SizedBox.square(
                dimension: PlixC.promptCardDismissSize,
                child: IconButton(tooltip: 'Dismiss', onPressed: onDismiss, icon: plixGlyph(PlixIcons.close, px.inkMuted)),
              )
            else
              const SizedBox(width: PlixC.promptCardPadding),
          ],
        ),
      ),
    );
  }
}
