// Hand-written. Search field (component.search in tokens.json, CR-06). S02, S04, S10, S30, S31, S42.
// Pinned, clean white with a 1 dp line-strong hairline at rest (2026-11-08, Mikky n005), Tag corner, never a pill. Clear (48 dp) appears once there is text.
// Focus: a 2 dp Orchid selected-border outline. Handle variant: the fixed "@" prefix (S42).
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

class PlixSearchField extends StatefulWidget {
  const PlixSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.handle = false,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
    this.filled = false,
    this.inkFocus = false,
  });

  /// Placeholder from the copy deck, e.g. "Search your university" (S04) or "Search for a handle" (S42).
  final String hint;
  final TextEditingController? controller;

  /// S42: shows the fixed "@" prefix; the user never types it.
  final bool handle;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// False offline on Explore: pair it with the reason "Connect to the internet to search Explore."
  final bool enabled;

  /// S30 and S10: surface-container-low, no hairline, a 2 dp ink ring on focus (n025 A).
  /// Library's quieter focus: a 2 dp ink outline on the grey field (prototype common.js wireLibrarySearch).
  final bool inkFocus;
  final bool filled;

  @override
  State<PlixSearchField> createState() => _PlixSearchFieldState();
}

class _PlixSearchFieldState extends State<PlixSearchField> {
  TextEditingController? _own;
  TextEditingController get _c => widget.controller ?? (_own ??= TextEditingController());
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(PlixSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_changed);
      _c.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _c.removeListener(_changed);
    _focus.dispose();
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(PlixC.searchRadius), borderSide: w == 0 ? BorderSide.none : BorderSide(color: c, width: w));
    return TextField(
      controller: _c,
      focusNode: _focus,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      style: PlixType.bodyLarge.copyWith(color: px.ink),
      cursorColor: cs.primary,
      decoration: InputDecoration(
        filled: true,
        // White at rest and on focus; focus adds the 2 dp Orchid outline (component.search.focused).
        // components.css .px-search:focus-within: white ground and the 2 dp Orchid outline (Mikky, 2026-11-30: the black outline was off).
        fillColor: widget.filled && (!_focus.hasFocus || widget.inkFocus) ? px.surfaceContainerLow : px.surface,
        hintText: widget.hint,
        hintStyle: PlixType.bodyLarge.copyWith(color: px.inkMuted),
        isDense: true,
        constraints: const BoxConstraints(minHeight: PlixC.searchHeight),
        contentPadding: const EdgeInsets.symmetric(vertical: PlixC.searchGap + PlixC.searchPaddingEnd * 2),
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(start: PlixC.searchPaddingStart, end: PlixC.searchGap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              plixGlyph(PlixIcons.search, px.inkMuted, size: PlixC.searchIconSize),
              if (widget.handle) ...[
                const SizedBox(width: PlixC.searchGap),
                ExcludeSemantics(child: Text('@', style: PlixType.bodyLarge.copyWith(color: px.inkMuted))),
              ],
            ],
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minHeight: PlixC.searchHeight),
        suffixIcon: _c.text.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(end: PlixC.searchPaddingEnd),
                child: SizedBox.square(
                  dimension: PlixC.searchClearSize,
                  child: IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _c.clear();
                      widget.onChanged?.call('');
                    },
                    icon: plixGlyph(PlixIcons.close, px.inkMuted),
                  ),
                ),
              ),
        border: border(px.lineStrong, widget.filled ? 0 : PlixC.searchBorderWidth),
        enabledBorder: border(px.lineStrong, widget.filled ? 0 : PlixC.searchBorderWidth),
        disabledBorder: border(px.lineStrong, widget.filled ? 0 : PlixC.searchBorderWidth),
        focusedBorder: border(widget.inkFocus ? px.ink : cs.primary, PlixC.searchFocusedBorderWidth),
      ),
    );
  }
}
