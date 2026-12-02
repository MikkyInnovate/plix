import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/catalogue_service.dart';
import '../../router/sheet_page.dart';
import '../../ui/plix_form_field.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_scale.dart';
import 'export_notes_sheet.dart';
import 'video_study_store.dart';

/// What the player is doing, for the controls row.
@immutable
class PlayerStatus {
  const PlayerStatus({this.ready = false, this.playing = false, this.rate = 1, this.time = 0, this.duration = 0});

  final bool ready;
  final bool playing;
  final double rate;
  final double time;
  final double duration;

  PlayerStatus copyWith({bool? ready, bool? playing, double? rate, double? time, double? duration}) => PlayerStatus(
        ready: ready ?? this.ready,
        playing: playing ?? this.playing,
        rate: rate ?? this.rate,
        time: time ?? this.time,
        duration: duration ?? this.duration,
      );
}

/// What the study tools can ask of the player.
abstract interface class VideoControls {
  ValueNotifier<PlayerStatus> get status;
  void play();
  void pause();
  void togglePlay();
  void seekBy(int seconds);
  void seekTo(int seconds);
  void setRate(double rate);

  /// Where the video is now, in whole seconds.
  Future<int> currentTime();
}

const List<double> _rates = [1, 1.25, 1.5, 2];

String _rateLabel(double r) => '${r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toString()}×';

/// The study tools under the video's title, in three tiers: the controls row (the thing you reach for), Notes (the
/// thing you make), then a quiet line of keep-it actions (course, bookmark, focus). While focus runs, the first two dim.
class VideoStudyPanel extends StatefulWidget {
  const VideoStudyPanel({
    super.key,
    required this.videoId,
    required this.title,
    required this.author,
    required this.controls,
    required this.focusing,
    required this.onFocus,
  });

  final String videoId;
  final String? title;
  final String? author;
  final VideoControls controls;
  final bool focusing;
  final VoidCallback onFocus;

  @override
  State<VideoStudyPanel> createState() => _VideoStudyPanelState();
}

class _VideoStudyPanelState extends State<VideoStudyPanel> {
  List<VideoNote> _notes = const [];
  String? _course;
  bool _saved = false;

  // The inline composer: open with the moment it was opened at.
  int? _composeAt;
  bool _resumeAfter = false;
  final TextEditingController _noteText = TextEditingController();
  final FocusNode _noteFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _noteText.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final notes = await VideoStudyStore.notes(widget.videoId);
    final course = await VideoStudyStore.course(widget.videoId);
    final saved = await VideoStudyStore.isSaved(widget.videoId);
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _course = course;
      _saved = saved;
    });
  }

  // ---- Export ----

  Future<void> _export() async {
    if (_composeAt != null) _closeComposer();
    await showExportNotesSheet(
      context,
      videoId: widget.videoId,
      title: widget.title,
      channel: widget.author,
      course: _course,
      notes: _notes,
    );
  }

  // ---- Notes ----

  Future<void> _startNote() async {
    final at = await widget.controls.currentTime();
    if (!mounted) return;
    // Pause while writing, so the moment doesn't run away; carry on after Save or Cancel.
    _resumeAfter = widget.controls.status.value.playing;
    if (_resumeAfter) widget.controls.pause();
    setState(() => _composeAt = at);
    _noteFocus.requestFocus();
  }

  void _closeComposer() {
    _noteText.clear();
    _noteFocus.unfocus();
    setState(() => _composeAt = null);
    if (_resumeAfter) widget.controls.play();
    _resumeAfter = false;
  }

  Future<void> _saveNote() async {
    final text = _noteText.text.trim();
    final at = _composeAt;
    if (text.isEmpty || at == null) return _closeComposer();
    final notes = await VideoStudyStore.addNote(widget.videoId, VideoNote(seconds: at, text: text, createdAt: DateTime.now()));
    if (!mounted) return;
    plixHaptic(PlixHaptic.light);
    setState(() => _notes = notes);
    _closeComposer();
  }

  Future<void> _deleteNote(VideoNote note) async {
    final notes = await VideoStudyStore.removeNote(widget.videoId, note);
    if (!mounted) return;
    setState(() => _notes = notes);
    showPlixSnack(context, 'Note deleted', action: 'Undo', onAction: () async {
      final back = await VideoStudyStore.addNote(widget.videoId, note);
      if (mounted) setState(() => _notes = back);
    });
  }

  // ---- Course and bookmark ----

  Future<void> _pickCourse() async {
    final picked = await showPlixSheet<String>(
      context,
      builder: (context) => VideoCoursePicker(current: _course),
    );
    if (picked == null || !mounted) return;
    await VideoStudyStore.setCourse(widget.videoId, picked);
    final now = await VideoStudyStore.course(widget.videoId);
    if (!mounted) return;
    setState(() => _course = now);
    plixHaptic(PlixHaptic.light);
    showPlixSnack(context, now == null ? 'Removed from the course' : 'Added to $now');
  }

  Future<void> _toggleSaved() async {
    final saved = await VideoStudyStore.toggleSaved(
      SavedVideo(id: widget.videoId, title: widget.title ?? 'YouTube video', author: widget.author, savedAt: DateTime.now()),
    );
    if (!mounted) return;
    setState(() => _saved = saved);
    if (saved) plixHaptic(PlixHaptic.light);
    showPlixSnack(context, saved ? 'Saved to Bookmarks' : 'Bookmark removed');
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dim = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedOpacity(
          opacity: widget.focusing ? 0.45 : 1,
          duration: dim.duration,
          curve: dim.curve,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: PlixSpace.s6),
              _ControlsRow(controls: widget.controls),
              const SizedBox(height: PlixSpace.s8),
              _notesSection(context),
            ],
          ),
        ),
        const SizedBox(height: PlixSpace.s8),
        _keepRow(context),
      ],
    );
  }

  Widget _notesSection(BuildContext context) {
    final px = PlixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Notes', style: PlixType.titleMedium.copyWith(color: px.ink)),
                      if (_notes.isNotEmpty)
                        TextSpan(text: '  ${_notes.length}', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ]),
                  ),
                ),
              ),
              if (_composeAt == null)
                ValueListenableBuilder<PlayerStatus>(
                  valueListenable: widget.controls.status,
                  builder: (context, s, _) => PlixQuietButton(
                    icon: PlixIcons.note,
                    label: s.ready ? 'Note at ${formatVideoTime(s.time)}' : 'Note',
                    labelStyle: PlixType.labelLarge.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    height: PlixC.chipTouchTarget,
                    onTap: s.ready ? _startNote : null,
                  ),
                ),
            ],
          ),
          if (_composeAt != null) ...[
            const SizedBox(height: PlixSpace.s4),
            _composer(context),
          ],
          const SizedBox(height: PlixSpace.s3),
          if (_notes.isEmpty && _composeAt == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
              child: Text(
                'Pin a thought to the moment it’s said. Tap a note later to jump back there.',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
            )
          else
            for (final n in _notes) _NoteRow(key: ObjectKey(n), note: n, onTap: () => widget.controls.seekTo(n.seconds), onDelete: () => _deleteNote(n)),
          // the notes, and a pasted transcript, as a PDF in the Library: once there's something to put in it
          if (_composeAt == null) ...[ // always: a transcript can be pasted with no notes (Mikky)
            const SizedBox(height: PlixSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-PlixSpace.s2, 0), // the icon lines up with the times above
                child: _QuietAction(
                  icon: exportNotesIcon,
                  label: exportNotesLabel,
                  semanticLabel: 'Export notes as PDF',
                  strong: true,
                  onTap: _export,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _composer(BuildContext context) {
    final px = PlixTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s4, PlixSpace.s3, PlixSpace.s3),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: PlixSpace.s1),
                child: Text(formatVideoTime(_composeAt!), style: _timeStyle(px)),
              ),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: TextField(
                  controller: _noteText,
                  focusNode: _noteFocus,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _saveNote(),
                  style: PlixType.bodyLarge.copyWith(color: px.ink),
                  cursorColor: px.ink,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'What’s worth remembering here?',
                    hintStyle: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlixSpace.s3),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: _closeComposer, child: Text('Cancel', style: PlixType.labelLarge.copyWith(color: px.inkMuted))),
              const SizedBox(width: PlixSpace.s2),
              ListenableBuilder(
                listenable: _noteText,
                builder: (context, _) => PlixQuietButton(
                  dark: true,
                  label: 'Save',
                  height: PlixSpace.s10,
                  onTap: _noteText.text.trim().isEmpty ? null : _saveNote,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The quiet line: what to do with this video beyond now. Text and icon, no fills, a hairline above.
  Widget _keepRow(BuildContext context) {
    final px = PlixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Divider(height: 1, thickness: 1, color: px.line),
          const SizedBox(height: PlixSpace.s3),
          Wrap(
            spacing: PlixSpace.s2,
            runSpacing: 0,
            children: [
              _QuietAction(
                icon: _course == null ? PlixIcons.book : PlixIcons.bookFill,
                label: _course == null ? 'Add to a course' : 'In $_course',
                semanticLabel: _course == null ? 'Add to a course' : 'In $_course. Change the course',
                strong: _course != null,
                onTap: _pickCourse,
              ),
              _QuietAction(
                icon: _saved ? PlixIcons.bookmarkFill : PlixIcons.bookmark,
                label: _saved ? 'Bookmarked' : 'Bookmark',
                semanticLabel: _saved ? 'Bookmarked. Remove the bookmark' : 'Bookmark this video',
                strong: _saved,
                onTap: _toggleSaved,
              ),
              // the 25-minute focus timer was removed: it confused more than it helped (Mikky, 2026-12-01)
            ],
          ),
        ],
      ),
    );
  }
}

TextStyle _timeStyle(PlixTheme px) =>
    PlixType.labelLarge.copyWith(color: px.link, fontFeatures: const [FontFeature.tabularFigures()]);

/// −10 s, play/pause, +10 s on the left; speed on the right.
class _ControlsRow extends StatelessWidget {
  const _ControlsRow({required this.controls});

  final VideoControls controls;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<PlayerStatus>(
      valueListenable: controls.status,
      builder: (context, s, _) {
        final on = s.ready;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen - PlixSpace.s2),
          child: Row(
            children: [
              _SkipButton(back: true, onTap: on ? () => controls.seekBy(-10) : null),
              const SizedBox(width: PlixSpace.s3),
              PressScale(
                onTap: on ? controls.togglePlay : null,
                semanticLabel: s.playing ? 'Pause' : 'Play',
                child: Container(
                  width: PlixSpace.s12,
                  height: PlixSpace.s12,
                  decoration: ShapeDecoration(
                    color: on ? cs.inverseSurface : px.ink.withValues(alpha: PlixOpacity.disabledContainer),
                    shape: const CircleBorder(),
                  ),
                  child: Icon(
                    s.playing ? PhosphorIconsFill.pause : PhosphorIconsFill.play,
                    size: PlixC.fabIconSize,
                    color: on ? cs.onInverseSurface : px.ink.withValues(alpha: PlixOpacity.disabledContent),
                  ),
                ),
              ),
              const SizedBox(width: PlixSpace.s3),
              _SkipButton(back: false, onTap: on ? () => controls.seekBy(10) : null),
              const Spacer(),
              _SpeedChip(
                rate: s.rate,
                onTap: on
                    ? () {
                        final i = _rates.indexWhere((r) => (r - s.rate).abs() < 0.01);
                        controls.setRate(_rates[(i + 1) % _rates.length]);
                      }
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.back, required this.onTap});

  final bool back;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final fg = onTap == null ? px.ink.withValues(alpha: PlixOpacity.disabledContent) : px.ink;
    return PressScale(
      onTap: onTap,
      semanticLabel: back ? 'Back 10 seconds' : 'Forward 10 seconds',
      child: SizedBox.square(
        dimension: PlixC.hitAreaMin,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(back ? PhosphorIconsRegular.arrowCounterClockwise : PhosphorIconsRegular.arrowClockwise, size: PlixSpace.s9, color: fg),
            Padding(
              padding: const EdgeInsets.only(top: PlixSpace.s1),
              child: Text('10', style: PlixType.labelSmall.copyWith(color: fg, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tap to step 1× → 1.25× → 1.5× → 2× → 1×. A chip, not a menu: one thumb, no aim.
class _SpeedChip extends StatelessWidget {
  const _SpeedChip({required this.rate, required this.onTap});

  final double rate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final off = onTap == null;
    final fg = off ? px.ink.withValues(alpha: PlixOpacity.disabledContent) : px.ink;
    final fast = (rate - 1).abs() > 0.01;
    return PressScale(
      onTap: onTap,
      semanticLabel: 'Speed ${_rateLabel(rate)}. Tap to change',
      child: SizedBox(
        height: PlixC.chipTouchTarget,
        child: Center(
          // a small grey pill that always fits "1.25×", no border (Mikky, 2026-12-01: "neat and clean, too big")
          child: Container(
            height: PlixSpace.s9,
            width: PlixSpace.s14,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fast && !off ? px.ink : px.surfaceContainer,
              borderRadius: BorderRadius.circular(PlixRadius.full),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _rateLabel(rate),
                maxLines: 1,
                style: PlixType.labelMedium.copyWith(
                  color: fast && !off ? px.surface : fg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One note: the moment (tap to jump there) and the words. Swipe left to delete.
class _NoteRow extends StatelessWidget {
  const _NoteRow({super.key, required this.note, required this.onTap, required this.onDelete});

  final VideoNote note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    return Dismissible(
      key: ObjectKey(note),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        HapticFeedback.selectionClick();
        onDelete();
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: PlixSpace.s6),
        decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(PlixRadius.card)),
        child: Icon(PlixIcons.del, color: cs.onErrorContainer, size: PlixC.buttonIconSize),
      ),
      child: PressScale(
        onTap: onTap,
        semanticLabel: 'At ${formatVideoTime(note.seconds)}: ${note.text}. Tap to jump there, swipe left to delete',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.hitAreaMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: PlixSpace.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: PlixSpace.s12, child: Text(formatVideoTime(note.seconds), style: _timeStyle(px))),
                const SizedBox(width: PlixSpace.s3),
                Expanded(child: Text(note.text, style: PlixType.bodyLarge.copyWith(color: px.ink))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A text-and-icon action for the quiet line. [strong] when it holds a choice (a course, a bookmark, a running timer).
class _QuietAction extends StatelessWidget {
  const _QuietAction({required this.icon, required this.label, required this.semanticLabel, required this.onTap, this.strong = false});

  final IconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final fg = strong ? px.ink : px.inkMuted;
    return PressScale(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixC.hitAreaMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: PlixC.buttonIconSize, color: fg),
              const SizedBox(width: PlixSpace.s3),
              Text(label, style: PlixType.labelLarge.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the student's courses: the code and its title.
typedef VideoCourse = ({String code, String title});

/// The sheet behind "Add to a course" (Mikky, 2026-12-01: "Not understandable, fix"). A line that says what it does,
/// the shared Plix field with an inline Add for any code, then "Your courses" (saved school, course and level via the
/// catalogue) as one rounded group: code bold, title muted, a radio on the right, the current course already on.
/// Picking one closes the sheet; the handle or a drag closes it without a change. Pops the code, or '' to remove.
class VideoCoursePicker extends StatefulWidget {
  const VideoCoursePicker({super.key, required this.current, this.courses});

  final String? current;

  /// Stand-in courses for renders and tests; null loads them from the catalogue.
  @visibleForTesting
  final Future<List<VideoCourse>>? courses;

  @override
  State<VideoCoursePicker> createState() => _VideoCoursePickerState();
}

class _VideoCoursePickerState extends State<VideoCoursePicker> {
  static Future<List<VideoCourse>>? _mine; // once per app run
  late final Future<List<VideoCourse>> _courses = widget.courses ?? (_mine ??= _loadMine());
  final TextEditingController _code = TextEditingController();
  late String? _picked = widget.current;
  bool _closing = false;

  static Future<List<VideoCourse>> _loadMine() async {
    try {
      final p = await SharedPreferences.getInstance();
      final list = await CatalogueService.instance.getCourses(
        departmentId: p.getString('chosen_department_id') ?? '',
        departmentName: p.getString('chosen_department'),
        level: p.getString('chosen_level') ?? '',
        institutionId: p.getString('chosen_institution_id'),
        semester: p.getString('chosen_semester') ?? '',
      );
      final seen = <String>{};
      return [
        for (final c in list)
          if (c.code.trim().isNotEmpty && seen.add(VideoStudyStore.normaliseCourseCode(c.code)))
            (code: VideoStudyStore.normaliseCourseCode(c.code), title: c.title),
      ];
    } catch (_) {
      _mine = null; // try again next time
      return const [];
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submitTyped() {
    final c = VideoStudyStore.normaliseCourseCode(_code.text);
    if (c.isNotEmpty) Navigator.of(context).pop(c);
  }

  /// The radio fills first, then the sheet goes (no beat with reduce motion).
  Future<void> _pick(String code) async {
    if (_closing) return;
    HapticFeedback.selectionClick();
    setState(() {
      _picked = code;
      _closing = true;
    });
    if (!MediaQuery.disableAnimationsOf(context)) await Future<void>.delayed(PlixMotion.stateChange.duration);
    if (mounted) Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final current = widget.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text('Add to a course', style: PlixType.headlineSmall.copyWith(color: px.ink))),
        const SizedBox(height: PlixSpace.s2),
        Text('Pick the course this video is for. It shows under that course.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
        const SizedBox(height: PlixSpace.s7),
        ListenableBuilder(
          listenable: _code,
          builder: (context, _) {
            final ready = _code.text.trim().isNotEmpty;
            return PlixFormTextField(
              label: 'Course code',
              controller: _code,
              hint: 'e.g. BCH 301',
              autocorrect: false,
              capitalization: TextCapitalization.characters,
              suffix: TextButton(
                onPressed: ready ? _submitTyped : null,
                style: TextButton.styleFrom(minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
                child: Text('Add', style: PlixType.labelLarge.copyWith(color: ready ? px.ink : px.inkMuted)),
              ),
            );
          },
        ),
        FutureBuilder<List<VideoCourse>>(
          future: _courses,
          builder: (context, snap) {
            final loading = snap.connectionState != ConnectionState.done;
            final mine = [...?snap.data];
            // a code typed in earlier still shows, on, at the top
            if (!loading && current != null && !mine.any((c) => c.code == current)) mine.insert(0, (code: current, title: ''));
            if (!loading && mine.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: PlixSpace.s8),
                Semantics(header: true, child: PlixFieldLabel('Your courses')),
                const SizedBox(height: plixFieldLabelGap),
                _InsetGroup(
                  children: loading
                      ? const [
                          Padding(padding: EdgeInsets.all(PlixSpace.s6), child: PlixSkeleton(height: PlixSpace.s9, radius: PlixRadius.small)),
                          Padding(padding: EdgeInsets.all(PlixSpace.s6), child: PlixSkeleton(height: PlixSpace.s9, radius: PlixRadius.small)),
                        ]
                      : [
                          for (final c in mine.take(24)) _CourseRow(course: c, picked: _picked, onPick: _pick),
                        ],
                ),
              ],
            );
          },
        ),
        if (current != null) ...[
          const SizedBox(height: PlixSpace.s5),
          _InsetGroup(children: [_RemoveRow(label: 'Remove from $current', onTap: () => Navigator.of(context).pop(''))]),
        ],
      ],
    );
  }
}

/// A rounded group of rows a step off the sheet (the field's fill), with hairlines between rows inset to the text.
class _InsetGroup extends StatelessWidget {
  const _InsetGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(PlixRadius.card),
      child: Material(
        color: dark ? px.surfaceContainer : px.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: PlixC.cardBorderWidth, thickness: PlixC.cardBorderWidth, indent: PlixSpace.s6, color: px.line),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// A course in "Your courses": code bold, title muted, the radio on the right. The whole row is the target.
class _CourseRow extends StatelessWidget {
  const _CourseRow({required this.course, required this.picked, required this.onPick});

  final VideoCourse course;
  final String? picked;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final hasTitle = course.title.trim().isNotEmpty;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onPick(course.code),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: hasTitle ? PlixC.listRowTwoLineMinHeight : PlixC.listRowMinHeight),
          child: Padding(
            padding: const EdgeInsets.only(left: PlixSpace.s6, right: PlixSpace.s2, top: PlixSpace.s4, bottom: PlixSpace.s4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.code, style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600)),
                      if (hasTitle)
                        Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
                RadioGroup<String>(
                  groupValue: picked,
                  onChanged: (v) => v == null ? null : onPick(v),
                  child: Radio<String>(value: course.code),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The quiet way out: error ink, no fill, only when the video has a course.
class _RemoveRow extends StatelessWidget {
  const _RemoveRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final err = Theme.of(context).colorScheme.error;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixC.listRowMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s6),
            child: Row(
              children: [
                Icon(PlixIcons.close, size: PlixIcon.sm, color: err),
                const SizedBox(width: PlixSpace.s4),
                Expanded(child: Text(label, style: PlixType.bodyLarge.copyWith(color: err))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
