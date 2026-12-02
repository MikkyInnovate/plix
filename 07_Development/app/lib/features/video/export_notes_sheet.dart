import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../app.dart' show PlixApp;
import '../../core/services/notes_pdf.dart';
import '../../core/services/transcript_parser.dart';
import '../../core/services/activity_log.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/sheet_page.dart';
import '../../ui/plix_form_field.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import 'video_study_store.dart';

/// The action's icon and words, in the notes section and on the sheet's button.
const IconData exportNotesIcon = PhosphorIconsRegular.filePdf;
const String exportNotesLabel = 'Export as PDF';

/// What the sheet saves into: the app's session, or a stand-in in tests.
typedef SaveNotesPdf = Future<PlixDocument> Function(NotesPdfInput input);

/// "Export notes" (Mikky approved, 2026-12-01): the note count, an optional pasted transcript, then Save PDF. The PDF
/// is the student's own words set as text ([NotesPdf]); no AI. Saved, the sheet closes and the banner offers Open (S12).
Future<void> showExportNotesSheet(
  BuildContext context, {
  required String videoId,
  required String? title,
  required String? channel,
  required String? course,
  required List<VideoNote> notes,
  AppSession? session,
  @visibleForTesting SaveNotesPdf? save,
}) {
  // taken from the screen, not the sheet: the banner and Open outlive the sheet
  final messenger = ScaffoldMessenger.maybeOf(context);
  final router = GoRouter.maybeOf(context);
  final appSession = session ?? context.findAncestorWidgetOfExactType<PlixApp>()?.session;
  return showPlixSheet<void>(
    context,
    builder: (_) => ExportNotesSheet(
      videoId: videoId,
      title: title,
      channel: channel,
      course: course,
      notes: notes,
      save: save ?? (input) => const NotesPdf().save(input),
      onSaved: (doc) {
        appSession?.addDocument(doc);
        ActivityLog.add(ActivityKind.exportedNotes, 'Saved video notes as ${doc.title}', target: doc.id, route: '/library/doc/${doc.id}');
        void open() => router?.push('/library/doc/${doc.id}');
        if (messenger != null) {
          showPlixSnackOn(messenger, 'Notes PDF saved', action: 'Open', onAction: open);
        } else if (context.mounted) {
          showPlixSnack(context, 'Notes PDF saved', action: 'Open', onAction: open);
        }
      },
    ),
  );
}

class ExportNotesSheet extends StatefulWidget {
  const ExportNotesSheet({
    super.key,
    required this.videoId,
    required this.title,
    required this.channel,
    required this.course,
    required this.notes,
    required this.save,
    required this.onSaved,
  });

  final String videoId;
  final String? title;
  final String? channel;
  final String? course;
  final List<VideoNote> notes;
  final SaveNotesPdf save;
  final ValueChanged<PlixDocument> onSaved;

  @override
  State<ExportNotesSheet> createState() => _ExportNotesSheetState();
}

class _ExportNotesSheetState extends State<ExportNotesSheet> {
  final TextEditingController _transcript = TextEditingController();
  bool _open = false;
  bool _saving = false;
  String? _restored;
  String _parsedFor = '';
  ParsedTranscript _parsed = ParsedTranscript.empty;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final t = await VideoStudyStore.transcript(widget.videoId);
    if (!mounted || t == null) return;
    _restored = t;
    setState(() {
      _transcript.text = t;
      _open = true;
    });
  }

  @override
  void dispose() {
    // keep what was pasted for next time, even without exporting
    final now = _transcript.text.trim();
    if (now != (_restored ?? '').trim()) VideoStudyStore.setTranscript(widget.videoId, now);
    _transcript.dispose();
    super.dispose();
  }

  ParsedTranscript get _parsedNow {
    final raw = _transcript.text;
    if (raw != _parsedFor) {
      _parsedFor = raw;
      _parsed = raw.trim().isEmpty ? ParsedTranscript.empty : parseTranscript(raw);
    }
    return _parsed;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      showPlixSnack(context, 'Nothing to paste. Copy the transcript on YouTube first.');
      return;
    }
    HapticFeedback.selectionClick();
    _transcript.text = text;
    _transcript.selection = TextSelection.collapsed(offset: text.length);
  }

  Future<void> _savePdf() async {
    if (_saving) return;
    final transcript = _open ? _parsedNow : ParsedTranscript.empty;
    final input = NotesPdfInput(
      videoId: widget.videoId,
      title: widget.title ?? 'YouTube video',
      channel: widget.channel,
      courseCode: widget.course,
      notes: [for (final n in widget.notes) (seconds: n.seconds, text: n.text)],
      transcript: transcript,
      date: DateTime.now(),
    );
    if (!input.hasContent) return;
    setState(() => _saving = true);
    try {
      final doc = await widget.save(input);
      if (!mounted) {
        widget.onSaved(doc);
        return;
      }
      plixHaptic(PlixHaptic.light);
      Navigator.of(context).pop();
      widget.onSaved(doc);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPlixSnack(context, 'The PDF didn’t save. Check your phone has space, then try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    final n = widget.notes.length;
    final muted = PlixType.bodyMedium.copyWith(color: px.inkMuted);

    return ListenableBuilder(
      listenable: _transcript,
      builder: (context, _) {
        final parsed = _parsedNow;
        final hasTranscript = _open && !parsed.isEmpty;
        final ready = n > 0 || hasTranscript;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text('Export notes', style: PlixType.headlineSmall.copyWith(color: px.ink))),
            const SizedBox(height: PlixSpace.s2),
            Text(
              n > 0
                  ? '${PlixFormat.countNoun(n, 'note', 'notes')}, each with its time. In the PDF, a time opens the video at that moment.'
                  : 'No notes yet. Add the transcript to save it as a PDF.',
              style: muted,
            ),
            const SizedBox(height: PlixSpace.s5),
            _ExpandRow(open: _open, onTap: () => setState(() => _open = !_open)),
            AnimatedSize(
              duration: motion.duration,
              curve: motion.curve,
              alignment: Alignment.topCenter,
              child: !_open
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: PlixSpace.s2),
                        Text('On YouTube, tap ••• → Show transcript, select all, copy, then paste here.', style: muted),
                        const SizedBox(height: PlixSpace.s5),
                        Row(
                          children: [
                            const Expanded(child: PlixFieldLabel('Transcript')),
                            TextButton.icon(
                              onPressed: _saving ? null : _paste,
                              style: TextButton.styleFrom(minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
                              icon: Icon(PhosphorIconsRegular.clipboardText, size: PlixIcon.sm, color: px.ink),
                              label: Text('Paste', style: PlixType.labelLarge.copyWith(color: px.ink)),
                            ),
                          ],
                        ),
                        const SizedBox(height: PlixSpace.s2),
                        TextField(
                          controller: _transcript,
                          enabled: !_saving,
                          minLines: 4,
                          maxLines: 8,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          style: PlixType.bodyMedium.copyWith(color: px.ink),
                          decoration: InputDecoration(
                            hintText: '0:00\nWelcome back…',
                            hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                          ),
                        ),
                        if (_transcript.text.trim().isNotEmpty)
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    parsed.timed
                                        ? '${PlixFormat.countNoun(parsed.cues, 'time', 'times')} found · ${PlixFormat.countNoun(parsed.paragraphs.where((p) => !p.heading).length, 'paragraph', 'paragraphs')}, about a minute each'
                                        : 'No times found · kept as ${PlixFormat.countNoun(parsed.paragraphs.length, 'paragraph', 'paragraphs')}',
                                    style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _saving ? null : _transcript.clear,
                                style: TextButton.styleFrom(minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
                                child: Text('Clear', style: PlixType.labelLarge.copyWith(color: px.inkMuted)),
                              ),
                            ],
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: PlixSpace.s6),
            PlixQuietButton(
              dark: true,
              expand: true,
              icon: _saving ? null : exportNotesIcon,
              label: _saving ? 'Saving PDF…' : 'Save PDF',
              onTap: ready && !_saving ? _savePdf : null,
            ),
            const SizedBox(height: PlixSpace.s2),
            Text('It goes to your Library as a new document.', textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
          ],
        );
      },
    );
  }
}

/// "Add the transcript" with a caret that turns; the whole 48 dp row is the target.
class _ExpandRow extends StatelessWidget {
  const _ExpandRow({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlixRadius.small),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.hitAreaMin),
          child: Row(
            children: [
              Icon(PhosphorIconsRegular.textAlignLeft, size: PlixC.buttonIconSize, color: px.ink),
              const SizedBox(width: PlixSpace.s3),
              Expanded(child: Text('Add the transcript', style: PlixType.labelLarge.copyWith(color: px.ink))),
              Text('Optional', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
              const SizedBox(width: PlixSpace.s2),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: motion.duration,
                curve: motion.curve,
                child: Icon(PlixIcons.down, size: PlixIcon.sm, color: px.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
