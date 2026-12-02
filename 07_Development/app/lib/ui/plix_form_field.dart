import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback, TextInputFormatter;
import 'package:plix_design_system/plix_design_system.dart';

// The app's one form field (components.css .px-field), shared by S05 sign-in, S06 Tag handle and S40 publish so every
// form reads the same: label above, a 56 dp box with 12 corners, the box filled a step off the sheet with a 1 dp
// line-strong hairline, 2 dp selected-border on focus (or while a picker is open), 2 dp error with the alert line.
// Mikky 2026-12-01 on S40 ("This outline is off"): the 1 dp field-border (#767676) outline drew the form as a stack of
// heavy boxes; the hairline is the S05 email form's, which he'd signed off that morning.

/// Space from a field's label to its box (and from a group's label to its chips' visual edge).
const double plixFieldLabelGap = PlixSpace.s3;

/// The box: surface in light, surface-container in dark (both a step off the sheet), hairline at rest.
BoxDecoration plixFieldDecoration(BuildContext context, {bool focused = false, bool error = false}) {
  final px = PlixTheme.of(context);
  final cs = Theme.of(context).colorScheme;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: dark ? px.surfaceContainer : px.surface,
    borderRadius: BorderRadius.circular(PlixC.inputRadius),
    border: Border.all(
      color: error
          ? cs.error
          : focused
              ? px.selectedBorder
              : px.lineStrong,
      width: error
          ? PlixC.inputErrorBorderWidth
          : focused
              ? PlixC.inputFocusedBorderWidth
              : PlixC.inputBorderWidth,
      strokeAlign: BorderSide.strokeAlignInside,
    ),
  );
}

/// The label above a field or a choice group: label-large ink; "· Required" in the regular weight, muted; primary while
/// its field has focus.
class PlixFieldLabel extends StatelessWidget {
  const PlixFieldLabel(this.text, {super.key, this.required = false, this.focused = false});

  final String text;
  final bool required;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final color = focused ? Theme.of(context).colorScheme.primary : px.ink;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: text),
        if (required) TextSpan(text: ' · Required', style: TextStyle(fontWeight: PlixType.bodySmall.fontWeight, color: px.inkMuted)),
      ]),
      style: PlixType.labelLarge.copyWith(color: color),
    );
  }
}

/// A helper or error line under a field (`.px-field__helper`): body-small, with the alert icon when it's an error.
class PlixFieldHelper extends StatelessWidget {
  const PlixFieldHelper(this.text, {super.key, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? Theme.of(context).colorScheme.error : PlixTheme.of(context).inkMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (error) ...[
          Padding(padding: const EdgeInsets.only(top: PlixSpace.s1), child: Icon(PlixIcons.alert, size: PlixIcon.sm, color: color)),
          const SizedBox(width: PlixSpace.s2),
        ],
        Expanded(child: Text(text, style: PlixType.bodySmall.copyWith(color: color))),
      ],
    );
  }
}

/// Label, box, helper: the column every field shares, so they all line up on the same edges.
class _FieldColumn extends StatelessWidget {
  const _FieldColumn({required this.label, required this.box, this.required = false, this.focused = false, this.line, this.error = false});

  final String label;
  final Widget box;
  final bool required;
  final bool focused;
  final String? line;
  final bool error;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlixFieldLabel(label, required: required, focused: focused && !error),
          const SizedBox(height: plixFieldLabelGap),
          box,
          if (line != null) ...[
            const SizedBox(height: PlixSpace.s2),
            PlixFieldHelper(line!, error: error),
          ],
        ],
      );
}

/// A text field.
class PlixFormTextField extends StatefulWidget {
  const PlixFormTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.required = false,
    this.helper,
    this.errorText,
    this.enabled = true,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.obscureText = false,
    this.autofillHints,
    this.onChanged,
    this.prefix,
    this.suffix,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;

  /// `.px-field__prefix`: a muted mark before the value, like the Tag's "@".
  final String? prefix;

  /// A trailing control inside the box, like the password's Show.
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final String? hint;
  final bool required;
  final String? helper;
  final String? errorText;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final bool autocorrect;
  final bool obscureText;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  @override
  State<PlixFormTextField> createState() => _PlixFormTextFieldState();
}

class _PlixFormTextFieldState extends State<PlixFormTextField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final focused = _focus.hasFocus;
    final error = widget.errorText != null;
    const none = InputBorder.none;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Opacity(
      opacity: widget.enabled ? 1 : PlixOpacity.disabledContent,
      child: _FieldColumn(
        label: widget.label,
        required: widget.required,
        focused: focused,
        error: error,
        line: widget.errorText ?? widget.helper,
        // The whole box takes the tap, not only the text line inside it.
        box: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.enabled ? _focus.requestFocus : null,
          child: AnimatedContainer(
          duration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
          curve: PlixMotion.stateChange.curve,
          constraints: const BoxConstraints(minHeight: PlixC.inputHeight),
          alignment: Alignment.centerLeft,
          padding: EdgeInsetsDirectional.only(start: PlixC.inputPaddingX, end: widget.suffix == null ? PlixC.inputPaddingX : PlixSpace.s2),
          decoration: plixFieldDecoration(context, focused: focused, error: error),
          child: Row(
            children: [
              if (widget.prefix case final p?) ...[
                Text(p, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
                const SizedBox(width: PlixSpace.s1),
              ],
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  keyboardType: widget.keyboardType,
                  textCapitalization: widget.capitalization,
                  autocorrect: widget.autocorrect,
                  enableSuggestions: widget.autocorrect,
                  obscureText: widget.obscureText,
                  autofillHints: widget.autofillHints,
                  onChanged: widget.onChanged,
                  inputFormatters: widget.inputFormatters,
                  style: PlixType.bodyLarge.copyWith(color: px.ink),
                  cursorColor: px.ink,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: none,
                    enabledBorder: none,
                    focusedBorder: none,
                    disabledBorder: none,
                    errorBorder: none,
                    focusedErrorBorder: none,
                    hintText: widget.hint,
                    hintStyle: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                  ),
                ),
              ),
              if (widget.suffix case final s?) s,
            ],
          ),
        ),
        ),
      ),
    );
  }
}

/// A dropdown field (`button.px-field__box`): the same box with the value and a caret that turns over while open,
/// opening Plix's menu (n092) as wide as the field, from its start edge.
class PlixFormPickField extends StatelessWidget {
  const PlixFormPickField({super.key, required this.label, required this.value, required this.options, required this.onChanged, this.required = false});

  final String label;
  final String value;
  final List<String> options;
  final bool required;

  /// Null disables the field.
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dur = reduce ? Duration.zero : PlixMotion.stateChange.duration;
    return LayoutBuilder(
      builder: (context, c) => MenuAnchor(
        useRootOverlay: true,
        style: MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(c.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(c.maxWidth, MediaQuery.sizeOf(context).height * 0.45)),
        ),
        alignmentOffset: const Offset(0, PlixSpace.s2),
        menuChildren: [
          for (final o in options)
            MenuItemButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onChanged?.call(o);
              },
              style: MenuItemButton.styleFrom(
                foregroundColor: px.ink,
                minimumSize: Size(c.maxWidth, PlixC.menuItemHeight),
                padding: const EdgeInsets.symmetric(horizontal: PlixC.menuItemPaddingX),
                textStyle: PlixType.bodyLarge,
                splashFactory: NoSplash.splashFactory,
              ),
              trailingIcon: o == value ? Icon(PlixIcons.tick, color: px.ink, size: PlixC.menuIconSize) : null,
              child: Semantics(selected: o == value, child: Text(o)),
            ),
        ],
        builder: (context, controller, _) {
          final open = controller.isOpen;
          return Opacity(
            opacity: onChanged == null ? PlixOpacity.disabledContent : 1,
            child: _FieldColumn(
              label: label,
              required: required,
              focused: open,
              box: Semantics(
                button: true,
                expanded: open,
                label: label,
                value: value,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChanged == null ? null : () => open ? controller.close() : controller.open(),
                  child: AnimatedContainer(
                    duration: dur,
                    curve: PlixMotion.stateChange.curve,
                    height: PlixC.inputHeight,
                    padding: const EdgeInsets.symmetric(horizontal: PlixC.inputPaddingX),
                    decoration: plixFieldDecoration(context, focused: open),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodyLarge.copyWith(color: px.ink)),
                        ),
                        const SizedBox(width: PlixSpace.s4),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: dur,
                          curve: PlixMotion.stateChange.curve,
                          child: Icon(PlixIcons.down, color: px.inkMuted, size: PlixIcon.md),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A field that only shows a value the student sets elsewhere (their university, set in Me): the same box, no caret.
class PlixFormStaticField extends StatelessWidget {
  const PlixFormStaticField({super.key, required this.label, required this.value, this.placeholder, this.helper, this.required = false});

  final String label;
  final String value;
  final String? placeholder;
  final String? helper;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final empty = value.isEmpty;
    return Semantics(
      container: true,
      child: _FieldColumn(
        label: label,
        required: required,
        line: helper,
        box: Container(
          constraints: const BoxConstraints(minHeight: PlixC.inputHeight),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: PlixC.inputPaddingX, vertical: PlixSpace.s5),
          decoration: plixFieldDecoration(context),
          child: Text(
            empty ? (placeholder ?? '') : value,
            style: PlixType.bodyLarge.copyWith(color: empty ? px.inkMuted : px.ink),
          ),
        ),
      ),
    );
  }
}
