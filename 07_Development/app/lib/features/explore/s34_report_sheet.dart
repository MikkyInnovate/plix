import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';

/// S34 · Report. Reasons and thanks are the voice deck §4.8 strings; the thanks never promises an outcome.
/// Nothing is sent yet: the report endpoint isn't wired (see AUDIT.md).
class S34ReportSheet extends StatefulWidget {
  const S34ReportSheet({super.key, required this.session, required this.resourceId});

  final AppSession session;
  final String resourceId;

  @override
  State<S34ReportSheet> createState() => _S34ReportSheetState();
}

class _S34ReportSheetState extends State<S34ReportSheet> {
  static const _reasons = [
    ('Wrong or misleading', null),
    ('Copyright, or it’s being sold', 'If it’s sold, it can’t be shared here.'),
    ('Unsafe or offensive', null),
    ('Duplicate or spam', null),
    ('Something else', null),
  ];

  /// Turns on the designed thanks once the report endpoint exists.
  static const bool _connected = false;

  String? _reason;
  bool _sent = false;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _send() {
    if (_connected) {
      setState(() => _sent = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    showPlixSnackOn(messenger, 'Reporting isn’t connected yet. Nothing was sent.');
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    if (_sent) {
      return PlixSheetFrame(
        children: [
          const SizedBox(height: PlixSpace.s4),
          const Center(child: PlixArt('s34-report-sent', width: PlixC.emptyStateArtSizeCompact, height: PlixSpace.s14 + PlixSpace.s9)),
          const SizedBox(height: PlixSpace.s5),
          Semantics(
            liveRegion: true,
            child: Text('Thanks. We’ll take a look.', textAlign: TextAlign.center, style: PlixType.headlineSmall.copyWith(color: px.ink)),
          ),
          const SizedBox(height: PlixSpace.s6),
          Center(child: PlixQuietButton(label: 'Done', color: px.surfaceContainer, onTap: () => context.pop())),
        ],
      );
    }
    return PlixSheetFrame(
      title: 'Report this resource',
      foot: [PlixSheetButton(label: 'Send report', onTap: _reason == null ? null : _send)],
      children: [
        for (final (label, helper) in _reasons)
          PlixRadioRow<String>(
            flush: true, // in line with the title and note field (Mikky, 2026-11-30)
            label: label,
            helper: helper,
            value: label,
            groupValue: _reason,
            onChanged: (v) => setState(() => _reason = v),
          ),
        const SizedBox(height: PlixSpace.s4),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Add a note (optional)'),
        ),
      ],
    );
  }
}
