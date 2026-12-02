import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/publish_fingerprint.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/routes.dart';

/// FR-PUB-06 on S12, under the status line: a Live document changed after publishing never updates itself. It says so
/// ("Changed since publishing", for as long as it's true) and offers a quiet prompt with Update / Not now. Update opens
/// S40 in update mode (same resource, same link); Not now hides the prompt until the file changes again.
///
/// Checks on show and whenever S12 rebuilds with the document (pages added, removed, reordered, rotated, edited all
/// rewrite the PDF and go through the session). The check is a stat; the file is only hashed when it moved.
class PublishUpdatePrompt extends StatefulWidget {
  const PublishUpdatePrompt({super.key, required this.session, required this.doc});

  final AppSession session;
  final PlixDocument doc;

  @override
  State<PublishUpdatePrompt> createState() => _PublishUpdatePromptState();
}

class _PublishUpdatePromptState extends State<PublishUpdatePrompt> {
  PublishDrift _drift = PublishDrift.unchanged;
  int _run = 0;

  String? get _pdf {
    final p = widget.doc.pageImages.isEmpty ? null : widget.doc.pageImages.first;
    return p != null && p.endsWith('.pdf') ? p : null;
  }

  PublishRecord? get _record => widget.doc.status == 'live' ? widget.session.publishRecord(widget.doc.id) : null;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(PublishUpdatePrompt old) {
    super.didUpdateWidget(old);
    // S12 rebuilds a lot (a page drag sets state per slot): only look again when the document or its record moved.
    final a = old.doc, b = widget.doc;
    final rec = widget.session.publishRecord(b.id);
    if (!identical(a, b) || a.status != b.status || !identical(rec, _checkedRecord)) _check();
  }

  PublishRecord? _checkedRecord;

  Future<void> _check() async {
    final run = ++_run;
    final rec = _record;
    _checkedRecord = widget.session.publishRecord(widget.doc.id);
    final pdf = _pdf;
    final drift = rec == null || pdf == null ? PublishDrift.unchanged : await PublishFingerprint.check(pdf, rec);
    if (!mounted || run != _run) return;
    // Remember the hash of a changed file, so the next open is a stat, not a hash.
    final now = drift.current;
    if (rec != null && now != null && now.sha256 != rec.published.sha256 && now != rec.seen) {
      widget.session.updatePublishRecord(widget.doc.id, rec.copyWith(seen: now), notify: false);
    }
    if (drift.changed != _drift.changed || drift.dismissed != _drift.dismissed) setState(() => _drift = drift);
  }

  void _notNow() {
    final rec = _record;
    final sha = _drift.current?.sha256;
    if (rec == null || sha == null) return;
    setState(() => _drift = PublishDrift(changed: true, dismissed: true, current: _drift.current));
    widget.session.updatePublishRecord(widget.doc.id, rec.copyWith(dismissedSha: sha));
  }

  void _update() => context.push(widget.session.signedIn ? '/publish/${widget.doc.id}' : '${R.s05}?reason=publish');

  @override
  Widget build(BuildContext context) {
    if (!_drift.changed || _record == null) return const SizedBox.shrink();
    final px = PlixTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sits right under the Live chip's line: the standing fact, after the prompt is put away too.
        Padding(
          padding: const EdgeInsets.only(top: PlixSpace.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PlixIcons.edit, size: PlixIcon.sm, color: px.inkMuted),
              const SizedBox(width: PlixSpace.s2),
              Text('Changed since publishing', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
            ],
          ),
        ),
        if (_drift.prompt)
          Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s5),
            child: _QuietPrompt(onUpdate: _update, onNotNow: _notNow),
          ),
      ],
    );
  }
}

/// The prompt card's ground and corners (component.prompt-card), quiet: no art, two text actions.
class _QuietPrompt extends StatelessWidget {
  const _QuietPrompt({required this.onUpdate, required this.onNotNow});

  final VoidCallback onUpdate;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    ButtonStyle text(Color c) => TextButton.styleFrom(
          foregroundColor: c,
          padding: const EdgeInsets.symmetric(horizontal: PlixC.buttonTextPaddingX),
        );
    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.only(start: PlixC.promptCardPadding, top: PlixC.promptCardPadding, end: PlixC.promptCardPadding, bottom: PlixSpace.s4),
        decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixC.promptCardRadius)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You changed this after publishing. Update the published version?',
              style: PlixType.bodyMedium.copyWith(color: px.ink),
            ),
            const SizedBox(height: PlixSpace.s2),
            // the text buttons' own padding hangs outside the text column (`.px-prompt__actions`)
            Transform.translate(
              offset: Offset(rtl ? PlixC.buttonTextPaddingX : -PlixC.buttonTextPaddingX, 0),
              child: Row(
                children: [
                  TextButton(onPressed: onUpdate, style: text(px.ink), child: const Text('Update')),
                  const SizedBox(width: PlixSpace.s2),
                  TextButton(onPressed: onNotNow, style: text(px.inkMuted), child: const Text('Not now')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
