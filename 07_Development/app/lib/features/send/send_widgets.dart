import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../ui/plix_art.dart';
import 'handle_lookup.dart';

/// S42's handle field: `.px-search` with only the fixed "@" (no search glyph), the page ground at rest and white with
/// the 2 dp Orchid outline on focus, Clear once there's text. A local copy of PlixSearchField's handle variant, which
/// still draws the magnifier before the "@".
class SendHandleField extends StatefulWidget {
  const SendHandleField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;

  @override
  State<SendHandleField> createState() => _SendHandleFieldState();
}

class _SendHandleFieldState extends State<SendHandleField> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_changed);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final focused = widget.focusNode.hasFocus;
    OutlineInputBorder border(Color c, double w) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(PlixC.searchRadius), borderSide: BorderSide(color: c, width: w));
    final body = PlixType.bodyLarge.copyWith(color: px.ink);
    return Opacity(
      opacity: widget.enabled ? 1 : PlixOpacity.disabledContent,
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: TextCapitalization.none,
        keyboardType: TextInputType.visiblePassword, // no autocorrect bar or capitals on a handle
        textInputAction: TextInputAction.search,
        style: body,
        cursorColor: cs.primary,
        decoration: InputDecoration(
          filled: true,
          // S42 a-pile: `.px-search { background: var(--plix-background) }` at rest, search-focused-bg (white) on focus
          fillColor: focused ? px.surface : px.background,
          hintText: 'Search for a handle',
          hintStyle: PlixType.bodyLarge.copyWith(color: px.inkMuted),
          isDense: true,
          constraints: const BoxConstraints(minHeight: PlixC.searchHeight),
          contentPadding: const EdgeInsets.symmetric(vertical: PlixC.searchGap + PlixC.searchPaddingEnd * 2),
          // `.px-search__prefix`: muted "@", body-large, a space-1 gap to the text
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(start: PlixC.searchPaddingStart, end: PlixSpace.s1),
            child: Center(widthFactor: 1, child: ExcludeSemantics(child: Text('@', style: PlixType.bodyLarge.copyWith(color: px.inkMuted)))),
          ),
          prefixIconConstraints: const BoxConstraints(minHeight: PlixC.searchHeight),
          suffixIcon: widget.controller.text.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(end: PlixC.searchPaddingEnd),
                  child: SizedBox.square(
                    dimension: PlixC.searchClearSize,
                    child: IconButton(
                      tooltip: 'Clear',
                      onPressed: () {
                        widget.controller.clear();
                        widget.onChanged('');
                      },
                      icon: Icon(PlixIcons.close, color: px.inkMuted),
                    ),
                  ),
                ),
          border: border(px.lineStrong, PlixC.searchBorderWidth),
          enabledBorder: border(px.lineStrong, PlixC.searchBorderWidth),
          disabledBorder: border(px.lineStrong, PlixC.searchBorderWidth),
          focusedBorder: border(cs.primary, PlixC.searchFocusedBorderWidth),
        ),
      ),
    );
  }
}

/// The file being sent (`.sd-file`): hairline card, the page, title, size and pages, and what kind of send it is.
class SendFileRow extends StatelessWidget {
  const SendFileRow({super.key, required this.thumb, required this.title, required this.meta, required this.public});

  final Widget thumb;
  final String title;
  final String meta;
  final bool public;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final small = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    return Container(
      padding: const EdgeInsets.all(PlixSpace.s4),
      margin: const EdgeInsets.only(bottom: PlixSpace.s5),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(PlixRadius.card), border: Border.all(color: px.line)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
            child: SizedBox(width: PlixSpace.s10, height: PlixSpace.s10 * PlixC.cardThumbnailRatio, child: thumb),
          ),
          const SizedBox(width: PlixSpace.s5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                const SizedBox(height: PlixSpace.s1),
                Text(meta, style: small),
                const SizedBox(height: PlixSpace.s2),
                Row(
                  children: [
                    Icon(public ? PlixIcons.globe : PhosphorIconsRegular.lock, size: PlixIcon.sm, color: px.inkMuted),
                    const SizedBox(width: PlixSpace.s2),
                    Expanded(child: Text(public ? 'Public resource' : 'Private copy, not published', style: small)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Someone picked (`.px-chip--input`): white, the rest hairline, their 20 dp Tag, the handle, and an x. Tap removes.
class SendRecipientChip extends StatelessWidget {
  const SendRecipientChip({super.key, required this.person, required this.onRemove});

  final SendPerson person;
  final VoidCallback onRemove;

  /// Everything in the chip but the handle's text: start pad, avatar, two gaps, the x, end pad.
  static const double chrome = PlixSpace.s2 + PlixSpace.s7 + PlixC.chipGap * 2 + PlixC.chipIconSize + PlixSpace.s5;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final br = BorderRadius.circular(PlixC.chipRadius);
    return Semantics(
      button: true,
      label: 'Remove ${person.handle}',
      excludeSemantics: true,
      child: PlixHitArea(
        onTap: onRemove,
        child: Material(
          color: px.surface,
          shape: RoundedRectangleBorder(borderRadius: br, side: BorderSide(color: px.lineStrong, width: PlixC.chipRestBorderWidth)),
          child: InkWell(
            onTap: onRemove,
            borderRadius: br,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: PlixC.chipHeight),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: PlixSpace.s2, end: PlixSpace.s5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlixTagAvatar(emoji: person.emoji, color: PlixTagColors.byId(person.colour), handle: person.handle, size: PlixSpace.s7),
                    const SizedBox(width: PlixC.chipGap),
                    Flexible(child: Text(person.handle, style: PlixType.labelMedium.copyWith(color: px.ink))),
                    const SizedBox(width: PlixC.chipGap),
                    Icon(PlixIcons.close, size: PlixC.chipIconSize, color: px.ink),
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

/// The picked chips (`.sd-chips`). At most two rows; the rest fold into "+N more", which shows them all, so the note
/// and Send always fit (S42 a-pile).
class SendRecipientChips extends StatefulWidget {
  const SendRecipientChips({super.key, required this.picked, required this.onRemove});

  final List<SendPerson> picked;
  final ValueChanged<SendPerson> onRemove;

  @override
  State<SendRecipientChips> createState() => _SendRecipientChipsState();
}

class _SendRecipientChipsState extends State<SendRecipientChips> {
  bool _all = false;

  /// How many chips fit in two rows of [width], leaving room for the "+N more" chip when some fold.
  int _fits(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String s) {
      final tp = TextPainter(text: TextSpan(text: s, style: PlixType.labelMedium), textScaler: scaler, textDirection: Directionality.of(context), maxLines: 1)
        ..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    final widths = [for (final p in widget.picked) (SendRecipientChip.chrome + measure(p.handle)).clamp(0.0, width)];
    int place(int n, {double extra = 0}) {
      // lays the first n chips (plus a trailing chip of width [extra]) and says how many rows they take
      var rows = 1;
      var x = 0.0;
      for (final w in [...widths.take(n), if (extra > 0) extra]) {
        if (x > 0 && x + PlixSpace.s4 + w > width) {
          rows++;
          x = w;
        } else {
          x += (x > 0 ? PlixSpace.s4 : 0) + w;
        }
      }
      return rows;
    }

    if (place(widths.length) <= 2) return widths.length;
    for (var n = widths.length - 1; n > 0; n--) {
      final more = PlixC.chipPaddingX * 2 + measure('+${widths.length - n} more');
      if (place(n, extra: more) <= 2) return n;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return LayoutBuilder(builder: (context, box) {
      final shown = _all ? widget.picked.length : _fits(context, box.maxWidth);
      final hidden = widget.picked.length - shown;
      return Semantics(
        container: true,
        label: 'Sending to',
        child: Wrap(
          spacing: PlixSpace.s4,
          runSpacing: PlixSpace.s4,
          children: [
            for (final p in widget.picked.take(shown)) SendRecipientChip(person: p, onRemove: () => widget.onRemove(p)),
            if (hidden > 0)
              Semantics(
                button: true,
                label: '$hidden more people. Show all',
                excludeSemantics: true,
                child: PlixHitArea(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _all = true);
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: PlixC.chipHeight),
                    padding: const EdgeInsets.symmetric(horizontal: PlixC.chipPaddingX),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: px.surface,
                      borderRadius: BorderRadius.circular(PlixC.chipRadius),
                      border: Border.all(color: px.lineStrong, width: PlixC.chipRestBorderWidth),
                    ),
                    child: Text('+${PlixFormat.count(hidden)} more', style: PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// A handle that matches (`.sd-row`): 40 dp Tag, the handle, their university, and a checkbox. The whole row toggles.
class SendMatchRow extends StatelessWidget {
  const SendMatchRow({super.key, required this.person, required this.picked, required this.onTap});

  final SendPerson person;
  final bool picked;

  /// Null when ten people are already picked and this one isn't among them.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final off = onTap == null;
    return Semantics(
      checked: picked,
      enabled: !off,
      label: '${person.handle}${person.university.isEmpty ? '' : ', ${person.university}'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: off ? null : onTap,
        borderRadius: BorderRadius.circular(PlixRadius.card),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.listRowTwoLineMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
            child: Row(
              children: [
                Opacity(
                  opacity: off ? PlixOpacity.disabledContent : 1,
                  child: PlixTagAvatar(emoji: person.emoji, color: PlixTagColors.byId(person.colour), handle: person.handle, size: PlixC.listRowLeadingSize),
                ),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(person.handle, style: PlixType.titleSmall.copyWith(color: px.ink)),
                      if (person.university.isNotEmpty) ...[
                        const SizedBox(height: PlixSpace.s1),
                        Text(person.university, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: PlixSpace.s5),
                Opacity(
                  opacity: off ? PlixOpacity.disabledContent : 1,
                  child: IgnorePointer(
                    child: SizedBox.square(
                      dimension: PlixC.checkboxSize,
                      child: Checkbox(value: picked, onChanged: (_) {}, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A one-line answer with its 05b spot (`.sd-msg`): no match, offline.
class SendMessage extends StatelessWidget {
  const SendMessage({super.key, required this.art, required this.text});

  final String art;
  final String text;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: PlixSpace.s5),
        padding: const EdgeInsets.all(PlixSpace.s4),
        decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: BorderRadius.circular(PlixRadius.card)),
        child: Row(
          children: [
            PlixArt(art, width: PlixSpace.s11, height: PlixSpace.s11),
            const SizedBox(width: PlixSpace.s5),
            Expanded(child: Text(text, style: PlixType.bodyMedium.copyWith(color: px.ink))),
          ],
        ),
      ),
    );
  }
}
