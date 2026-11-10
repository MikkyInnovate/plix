// Hand-written. Dialog (component.dialog in tokens.json, CR-07). Only for a decision that can't be undone,
// or one short text field (rename, new folder). Everything else is a bottom sheet. dialogTheme styles it:
// surface-container-low, radius 22, the 32% scrim, no shadow. Initial focus goes to the safe action.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';

class PlixDialog extends StatelessWidget {
  const PlixDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.body,
    this.field,
    this.cancelLabel = 'Not now',
    this.destructive = false,
    this.loading = false,
    this.onConfirm,
    this.onCancel,
  });

  /// Names the act: "Delete account".
  final String title;

  /// Repeats the act ("Delete account"), never "Yes" or "OK".
  final String confirmLabel;

  /// What will happen or be lost.
  final String? body;

  /// One text field at most (rename, new folder).
  final Widget? field;
  final String cancelLabel;

  /// Danger style (PlixButtonStyles.danger) for acts that can't be undone.
  final bool destructive;

  /// Keeps the label, adds a spinner, and blocks a second tap.
  final bool loading;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final Widget confirmChild = loading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox.square(
                dimension: PlixC.buttonIconSize,
                // 2 dp ring: the same strong border width the system uses for focus and checkboxes.
                child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth),
              ),
              const SizedBox(width: PlixC.buttonGap),
              Text(confirmLabel),
            ],
          )
        : Text(confirmLabel);
    // Width comes from dialogTheme.insetPadding on phones (component.dialog.min-width 280 / max-width 360).
    return AlertDialog(
        title: Text(title),
        content: (body == null && field == null)
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (body != null) Text(body!, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                  if (body != null && field != null) const SizedBox(height: PlixC.dialogGap * 2),
                  if (field != null) field!,
                ],
              ),
        actions: [
          TextButton(
            autofocus: field == null,
            onPressed: loading ? null : (onCancel ?? () { Navigator.of(context).maybePop(); }),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive ? PlixButtonStyles.danger(context) : null,
            onPressed: loading ? null : onConfirm,
            child: Semantics(label: loading ? '$confirmLabel, in progress' : null, child: confirmChild),
          ),
        ],
    );
  }
}

/// A confirm dialog. Returns true when the person confirms.
Future<bool> showPlixConfirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? body,
  String cancelLabel = 'Not now',
  bool destructive = false,
}) async {
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => PlixDialog(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
      onCancel: () => Navigator.of(ctx).pop(false),
      onConfirm: () => Navigator.of(ctx).pop(true),
    ),
  );
  return ok ?? false;
}

/// A dialog with one text field (S10 new folder, S12 rename). Returns the trimmed text, or null.
Future<String?> showPlixTextFieldDialog(
  BuildContext context, {
  required String title,
  required String fieldLabel,
  required String confirmLabel,
  String initialValue = '',
  String cancelLabel = 'Not now',
}) {
  final TextEditingController c = TextEditingController(text: initialValue);
  return showDialog<String>(
    context: context,
    builder: (ctx) => PlixDialog(
      title: title,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      field: TextField(
        controller: c,
        autofocus: true,
        decoration: InputDecoration(labelText: fieldLabel),
        onSubmitted: (v) => Navigator.of(ctx).pop(v.trim().isEmpty ? null : v.trim()),
      ),
      onCancel: () => Navigator.of(ctx).pop(),
      onConfirm: () => Navigator.of(ctx).pop(c.text.trim().isEmpty ? null : c.text.trim()),
    ),
  ).whenComplete(c.dispose);
}
