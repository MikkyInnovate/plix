import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../annotate/annotate.dart' show annotateLog;
import '../../core/services/capture_draft.dart';
import '../../core/services/activity_log.dart';
import '../../core/services/capture_service.dart';
import '../../core/services/doc_history.dart';
import '../../core/services/document_files.dart';
import '../../core/services/image_compressor.dart';
import '../../core/services/library_store.dart';
import '../../core/services/page_edit.dart';
import '../../core/services/pdf_engine_impl.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/pages_added.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_snack.dart';
import 'adjust_edges_screen.dart';

/// S21 · Save Sheet (FR-DOC-02/03/05, AC-DOC-02).
/// Matches design prototype: page fan preview, editable title, grouped card
/// with Save to, Folder, Course, Level, Quality, and full-width black Save pill.
/// Saves on the phone only (local-first, FR-DOC-06). Publishing is a separate,
/// deliberate step from the document (S40, FR-PUB-05). Decision 2026-11-23.
class S21SaveSheet extends StatefulWidget {
  const S21SaveSheet({
    super.key,
    required this.session,
    this.pageCount = 4,
    this.initialTitle,
    this.initialMb,
    this.initialCourse,
    this.initialFolder,
    this.initialLevel,
    this.targetDocId,
    this.filePath,
    this.capture = const CaptureService(),
  });

  final AppSession session;
  final int pageCount;
  final String? initialTitle;
  final double? initialMb;
  final String? initialCourse;
  final String? initialFolder;
  final String? initialLevel;
  final String? targetDocId;
  final String? filePath;
  final CaptureService capture;

  @override
  State<S21SaveSheet> createState() => _S21SaveSheetState();
}

enum _SaveQuality { standard, textMode }

class _S21SaveSheetState extends State<S21SaveSheet> {
  bool _createNew = true;
  String? _selectedExistingDocId;

  late final TextEditingController _titleController;
  late final TextEditingController _courseController;
  final FocusNode _courseFocusNode = FocusNode();

  String? _selectedFolder;
  late String _selectedLevel;
  _SaveQuality _quality = _SaveQuality.standard; // Mikky, 2026-12-01: Standard by default (the design)
  bool _isEditingTitle = false;

  /// The scan or import being saved (S20/S22 hand it over through the session).
  CaptureDraft? _draft;
  bool _saving = false;
  bool _saved = false;
  CaptureService get _capture => widget.capture;

  int get _pageCount => _draft?.pageCount ?? widget.pageCount;

  /// Pages can only be added to the person's own documents, not to downloads.
  List<PlixDocument> get _ownDocs => widget.session.documents.where(LibraryStore.isOwn).toList();

  /// Quality only changes how scanned photos are compressed (FR-DOC-05).
  bool get _showQuality => _draft?.isImage ?? true;

  @override
  void initState() {
    super.initState();
    _draft = widget.session.pendingCapture;
    _fromDrive = widget.session.pendingCaptureFromDrive;
    widget.session.pendingCaptureFromDrive = false;
    final suggested = widget.initialTitle?.isNotEmpty == true ? widget.initialTitle : _draft?.suggestedTitle;
    final defaultTitle = suggested?.isNotEmpty == true
        ? suggested!
        : 'Notes, ${_formatCurrentDate()}';

    _titleController = TextEditingController(text: defaultTitle);
    _courseController = TextEditingController(text: widget.initialCourse ?? '');

    _selectedFolder = widget.initialFolder;
    _selectedLevel = widget.initialLevel?.isNotEmpty == true
        ? _normalizeLevel(widget.initialLevel!)
        : (widget.session.chosenLevel.isNotEmpty
            ? _normalizeLevel(widget.session.chosenLevel)
            : '300 Level');

    if (widget.targetDocId != null) {
      _createNew = false;
      _selectedExistingDocId = widget.targetDocId;
    } else if (_ownDocs.isNotEmpty) {
      // AC-DOC-02: the most recently edited document is preselected.
      _createNew = false;
      _selectedExistingDocId = _ownDocs.first.id;
    }
  }

  String _normalizeLevel(String level) {
    if (level.contains('100') || level.contains('1')) return '100 Level';
    if (level.contains('200') || level.contains('2')) return '200 Level';
    if (level.contains('300') || level.contains('3')) return '300 Level';
    if (level.contains('400') || level.contains('4')) return '400 Level';
    if (level.contains('500') || level.contains('5')) return '500 Level';
    return level;
  }

  static String _formatCurrentDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dayName = days[now.weekday - 1];
    final monthName = months[now.month - 1];
    return '$dayName ${now.day} $monthName';
  }

  @override
  void dispose() {
    // Closed without saving: "Cancel → back, nothing saved". Drop the capture.
    // Swiped away mid-save: the save carries on and owns the pages (discarding here deleted them under it).
    final draft = _draft;
    if (!_saved && !_saving && draft != null) {
      if (identical(widget.session.pendingCapture, draft)) widget.session.pendingCapture = null;
      _capture.discard(draft);
    }
    _titleController.dispose();
    _courseController.dispose();
    _courseFocusNode.dispose();
    super.dispose();
  }

  static double _mb(int bytes) => double.parse((bytes / 1000000).toStringAsFixed(2));

  /// The capture came from a Google Drive link (Activity says so).
  bool _fromDrive = false;

  /// One Activity line for a saved capture.
  void _logSaved(CaptureDraft draft, String docId, String title, int pages, {required bool added, ActivityUndo? undo}) {
    final n = pages == 1 ? '1 page' : '$pages pages';
    final (ActivityKind kind, String text) = _fromDrive
        ? (ActivityKind.driveImport, added ? 'Added $n from Google Drive to $title' : 'Imported $title from Google Drive')
        : added
            ? (ActivityKind.addedPages, 'Added $n to $title')
            : draft.kind == CaptureKind.scan
                ? (ActivityKind.scanned, 'Scanned $title · $n')
                : (ActivityKind.imported, 'Imported $title · $n');
    ActivityLog.add(kind, text, target: docId, route: '/library/doc/$docId', undo: undo);
  }

  Future<void> _onSave() async {
    final draft = _draft;
    if (draft == null || _saving) return;

    final title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'Notes, ${_formatCurrentDate()}';
    final course = _courseController.text.trim();

    // Determine target folder name (or course folder)
    String? folderName = _selectedFolder;
    if ((folderName == null || folderName.isEmpty) && course.isNotEmpty) {
      folderName = course;
    }

    final quality = _quality == _SaveQuality.textMode ? PageQuality.textMode : PageQuality.standard;
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    setState(() => _saving = true);
    final timer = Stopwatch()..start(); // perf: Save tap → document ready, in the phone's annotate log

    PlixDocument? target;
    try {
      if (_createNew || _selectedExistingDocId == null) {
        // ○ New document
        final docId = 'doc_${now.millisecondsSinceEpoch}';
        final saved = await _capture.saveAsNew(draft, docId, quality);
        annotateLog('perf save→document ready ${timer.elapsedMilliseconds} ms (new, ${saved.addedPages} pages, ${quality.name})');
        _ensureFolder(folderName);
        widget.session.addDocument(PlixDocument(
          id: docId,
          title: title,
          pages: saved.totalPages,
          mb: _mb(saved.sizeBytes),
          updatedAt: now,
          courseCode: course.isNotEmpty ? course : 'NOTE',
          level: _selectedLevel,
          folder: folderName,
          subject: course,
          pageImages: [saved.pdfPath],
          sessions: [ClassSession(date: now, pageCount: saved.addedPages)],
        ));
        _logSaved(draft, docId, title, saved.addedPages, added: false);
        _markSaved();
        // T1 Undo takes back what was just made: erased, not kept in Recently deleted.
        _openDocument(docId, saved.addedPages, onUndo: () => widget.session.deleteDocument(docId, permanent: true));
      } else {
        // ◉ Add to an existing document: new pages at the end (FR-DOC-03).
        target = widget.session.documents.cast<PlixDocument?>().firstWhere(
              (d) => d?.id == _selectedExistingDocId,
              orElse: () => null,
            );
        final pdfPath = target != null && target.pageImages.isNotEmpty ? target.pageImages.first : null;
        if (target == null || pdfPath == null || !File(pdfPath).existsSync()) {
          throw const FileSystemException('target document file missing');
        }
        final before = target;
        final undoCopy = '$pdfPath.undo';
        await File(pdfPath).copy(undoCopy); // T1 Undo restores exactly (AC-DOC-07)
        // The document as it was goes into History too (restorable after T1's bar has gone). A copy that fails doesn't
        // stop the save: T1's own copy still covers Undo.
        String? kept;
        try {
          kept = (await DocHistory.taker(before.id, HistoryNote(action: 'addPages', label: 'Added ${draft.pageCount == 1 ? '1 page' : '${draft.pageCount} pages'}', before: before)))?.id;
        } catch (e) {
          debugPrint('S21 history: $e');
        }
        final saved = await _capture.appendTo(draft, before.id, pdfPath, quality);
        annotateLog('perf save→document ready ${timer.elapsedMilliseconds} ms (add, ${saved.addedPages} pages, ${quality.name})');
        widget.session.updateDocument(before.copyWith(
          pages: saved.totalPages,
          mb: _mb(saved.sizeBytes),
          updatedAt: now,
          sessions: [ClassSession(date: now, pageCount: saved.addedPages), ...before.sessions],
        ));
        _logSaved(draft, before.id, before.title, saved.addedPages, added: true, undo: kept == null ? null : ActivityUndo.history(before.id, kept));
        _markSaved();
        _openDocument(
          before.id,
          saved.addedPages,
          onUndo: () async {
            await File(undoCopy).rename(pdfPath);
            widget.session.updateDocument(before);
          },
          onKept: () => File(undoCopy).delete().catchError((_) => File(undoCopy)),
        );
      }
    } on TooManyPagesException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _createNew = true; // S21 300-page state: offer a new document (audit M13, assumed)
      });
      showPlixSnackOn(messenger, '${target?.title ?? 'That document'} can’t take $_pageCount more pages. A document holds up to 300. Save as a new document instead.');
    } on FileSystemException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final full = e.osError?.errorCode == 28; // ENOSPC
      showPlixSnackOn(messenger, full
            ? 'Your phone is full. Free up space and try again. Nothing was lost.'
            : 'We couldn’t save that. Try again. Nothing was lost.');
    } catch (e) {
      debugPrint('S21 save failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      showPlixSnackOn(messenger, 'We couldn’t save that. Try again. Nothing was lost.');
    }
  }

  void _ensureFolder(String? folderName) {
    if (folderName == null || folderName.isEmpty) return;
    final exists = widget.session.folders.any((f) => f.name.toLowerCase() == folderName.toLowerCase());
    if (!exists) widget.session.addFolder(folderName);
  }

  void _markSaved() {
    _saved = true;
    if (identical(widget.session.pendingCapture, _draft)) widget.session.pendingCapture = null;
  }

  /// Into the Library: S12 with T1 "Added 4 pages to MTH 101 notes · Undo" (FS S21, PRD FR-DOC-02).
  void _openDocument(
    String docId,
    int added, {
    required FutureOr<void> Function() onUndo,
    FutureOr<void> Function()? onKept,
  }) {
    if (!mounted) return;
    // T1 "Counted in": S12 shows the bar; Undo and keep are the ones above.
    PagesAdded.announce(PagesAdded(docId: docId, count: added, onUndo: onUndo, onKept: onKept));
    context.go('/library/doc/$docId');
  }

  // ---------- UI (S21 · A The pile: UI_Screens/S21-save-sheet, s1.css .s21-*) ----------

  /// Pages shown in the pile: the scan's own photos, else plain paper (never drawn stand-ins).
  int _peek = 0;

  /// Pages edited before saving: the picture as captured and what was done to it, so opening Edit page again starts
  /// from the whole picture with the last corners and filter in place.
  final Map<int, (String, PageEdit)> _edits = {};

  bool get _canEdit => !_saving && (_draft?.isImage ?? false) && _draft!.jpegPaths.isNotEmpty;

  /// Edit page for page [page] (from 0): crop, turn and filter. The edited copy stands in for it in the capture.
  bool _editing = false;

  Future<void> _editPage(int page) async {
    final draft = _draft;
    if (draft == null || !_canEdit || page >= draft.jpegPaths.length || _editing) return;
    final prior = _edits[page];
    final original = prior?.$1 ?? draft.jpegPaths[page];
    final out = '${draft.inboxDir}/edit_${(page + 1).toString().padLeft(3, '0')}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    _editing = true; // a fast double tap would open two editors, the first one's file orphaned
    final r = await EditPageScreen.open(context, imagePath: original, outputPath: out, initial: prior?.$2 ?? PageEdit.none)
        .whenComplete(() => _editing = false);
    if (r == null || !mounted || !identical(_draft, draft)) return;
    final paths = [...draft.jpegPaths];
    final was = paths[page];
    paths[page] = r.path;
    if (was != original && was != r.path) DocumentFiles.deleteQuietly(was); // the last edit, now replaced
    final next = CaptureDraft(
      kind: draft.kind,
      inboxDir: draft.inboxDir,
      pageCount: draft.pageCount,
      jpegPaths: paths,
      pdfPath: draft.pdfPath,
      suggestedTitle: draft.suggestedTitle,
      sizeBytes: draft.sizeBytes,
    );
    if (identical(widget.session.pendingCapture, draft)) widget.session.pendingCapture = next;
    setState(() {
      _draft = next;
      if (r.edit.isNone) {
        _edits.remove(page);
      } else {
        _edits[page] = (original, r.edit);
      }
    });
  }

  Future<void> _newFolder() async {
    final name = await showPlixTextFieldDialog(context, title: 'New folder', fieldLabel: 'Folder name', confirmLabel: 'Create');
    if (name == null || !mounted) return;
    _ensureFolder(name);
    setState(() => _selectedFolder = name);
  }

  static String _updated(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[d.weekday - 1]} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
  }

  PlixDocument? get _target => _createNew
      ? null
      : widget.session.documents.cast<PlixDocument?>().firstWhere((d) => d?.id == _selectedExistingDocId, orElse: () => null);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final target = _target;
    final adding = target != null;
    final docs = _ownDocs;

    final rows = <Widget>[
      if (docs.isNotEmpty && widget.targetDocId == null)
        _menuRow(
          label: 'Save to',
          value: adding ? target.title : 'New document',
          items: [
            ('New document', !adding, () => setState(() => _createNew = true)),
            for (final d in docs)
              (d.title, adding && target.id == d.id, () => setState(() {
                    _createNew = false;
                    _selectedExistingDocId = d.id;
                  })),
          ],
        ),
      // A new document takes a folder and a course (adding pages keeps the document's own).
      if (!adding) ...[
        _menuRow(
          label: 'Folder',
          value: _selectedFolder ?? 'None',
          items: [
            ('None', _selectedFolder == null, () => setState(() => _selectedFolder = null)),
            for (final f in widget.session.folders) (f.name, _selectedFolder == f.name, () => setState(() => _selectedFolder = f.name)),
            ('New folder…', false, _newFolder),
          ],
        ),
        _courseRow(px),
      ],
      if (_showQuality) _qualityRow(px),
    ];

    return Container(
      decoration: BoxDecoration(
        color: px.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(PlixC.sheetPadding, PlixSpace.s5, PlixC.sheetPadding, PlixSpace.s5 + PlixSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: PlixSpace.s9,
                  height: PlixSpace.s2,
                  decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
                ),
              ),
              const SizedBox(height: PlixSpace.s6),
              _pile(context),
              if (_draft?.isImage ?? false)
                Center(
                  child: TextButton.icon(
                    onPressed: _canEdit ? () => _editPage(_peek) : null,
                    style: TextButton.styleFrom(
                      foregroundColor: px.ink,
                      minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                      textStyle: PlixType.labelLarge,
                    ),
                    icon: Icon(PhosphorIconsRegular.crop, size: PlixIcon.md),
                    label: Text(_pageCount > 1 ? 'Edit page ${_peek + 1}' : 'Edit page'),
                  ),
                )
              else
                const SizedBox(height: PlixSpace.s5 + PlixSpace.s3),
              _head(px, target),
              const SizedBox(height: PlixSpace.s5),
              if (rows.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  child: ColoredBox(
                    color: px.surface,
                    child: Column(
                      children: [
                        for (final (i, r) in rows.indexed) ...[
                          // .s21-row + .s21-row: a hairline in surface-container; Folder and Course read as one group
                          if (i > 0 && r is! _CourseRowMarker) Divider(height: PlixC.inputBorderWidth, thickness: PlixC.inputBorderWidth, color: px.surfaceContainer),
                          r,
                        ],
                      ],
                    ),
                  ),
                ),
              // Quality is chosen per save (Standard every time the sheet opens) and only changes how this capture is
              // compressed, so the line under it says so for either choice.
              if (_showQuality)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: PlixSpace.s2, start: PlixSpace.s5),
                  child: Text(
                    _quality == _SaveQuality.textMode ? 'Just this save: smaller, high-contrast pages.' : 'Just this save: pages stay as scanned.',
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                  ),
                ),
              const SizedBox(height: PlixSpace.s2 + PlixSpace.s5),
              // The sheet's main action: the glossy button, which stays itself while it saves (Mikky, 2026-11-30).
              PlixSheetButton(
                label: 'Save',
                onTap: _draft == null ? null : (_saving ? () {} : _onSave),
                child: _saving
                    ? const SizedBox.square(
                        dimension: PlixC.buttonIconSize,
                        child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth, color: PlixPalette.neutral0),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The pile (.s21-pile): up to three pages fanned ±6° and 32 apart, the front one straight; tap looks through them.
  Widget _pile(BuildContext context) {
    final n = _pageCount;
    final shots = _draft?.isImage == true ? _draft!.jpegPaths : const <String>[];
    const h = PlixSpace.s14 * 2.3; // 184
    const w = h / 1.414;
    const deg = 0.1047; // 6°
    Widget card(int slot) {
      final page = n == 0 ? 0 : (_peek + slot) % n;
      final path = page < shots.length ? shots[page] : null;
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: PlixPalette.grey0, // paper is white in both themes
          borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
          border: Border.all(color: PlixPalette.grey100, strokeAlign: BorderSide.strokeAlignOutside),
        ),
        clipBehavior: Clip.antiAlias,
        child: path == null ? null : Image.file(File(path), fit: BoxFit.cover, cacheWidth: (w * 3).round(), errorBuilder: (context, error, stack) => const SizedBox()),
      );
    }

    final slots = [if (n > 2) 2, if (n > 1) 1, 0];
    void next() => setState(() => _peek = (_peek + 1) % n);
    // Tap the front page to edit it (a scan or photos); a PDF's pile still taps through. Swipe looks through either.
    final VoidCallback? tap = _canEdit ? () => _editPage(_peek) : (n > 1 ? next : null);
    return Semantics(
      label: 'Scanned pages. Page ${_peek + 1} of $n.',
      hint: _canEdit ? 'Edit page' : null,
      button: tap != null,
      onTap: tap,
      customSemanticsActions: _canEdit && n > 1 ? {const CustomSemanticsAction(label: 'Next page'): next} : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        onHorizontalDragEnd: n > 1
            ? (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() < 50) return;
                setState(() => _peek = (_peek + (v < 0 ? 1 : n - 1)) % n);
              }
            : null,
        child: SizedBox(
          height: h + PlixSpace.s3,
          child: Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: [
              for (final s in slots)
                AnimatedSlide(
                  offset: Offset(s == 1 ? PlixSpace.s9 / w : s == 2 ? -PlixSpace.s9 / w : 0, 0),
                  duration: PlixMotion.stateChange.duration,
                  curve: PlixMotion.stateChange.curve,
                  child: Transform.rotate(angle: s == 1 ? deg : s == 2 ? -deg : 0, child: card(s)),
                ),
              if (n > 1)
                Positioned(
                  bottom: 0,
                  child: PlixPageCounter(current: _peek + 1, total: n),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// .s21-head: the title in headline-small, centred, with a quiet pen on the right; the page count under it.
  /// Adding to a document shows that document, read only: "Add to · 46 pages · Updated Tue 9:00".
  Widget _head(PlixThemeData px, PlixDocument? target) {
    final title = PlixType.headlineSmall.copyWith(color: px.ink);
    final sub = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    if (target != null) {
      return Column(
        children: [
          Text(target.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: title),
          const SizedBox(height: PlixSpace.s1),
          Text('Add to · ${PlixFormat.countNoun(target.pages, 'page', 'pages')} · Updated ${_updated(target.updatedAt)}', textAlign: TextAlign.center, style: sub),
        ],
      );
    }
    final shown = _titleController.text.isNotEmpty ? _titleController.text : 'Notes, ${_formatCurrentDate()}';
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: PlixSpace.s11 / 2),
            Expanded(
              child: _isEditingTitle
                  ? TextField(
                      controller: _titleController,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      textInputAction: TextInputAction.done,
                      style: title,
                      cursorColor: px.ink,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: px.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small), borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small), borderSide: BorderSide.none),
                      ),
                      onSubmitted: (_) => setState(() => _isEditingTitle = false),
                      onTapOutside: (_) => setState(() => _isEditingTitle = false),
                    )
                  : GestureDetector(
                      onTap: () => setState(() => _isEditingTitle = true),
                      child: Text(shown, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: title),
                    ),
            ),
            SizedBox(
              width: PlixSpace.s11 / 2,
              height: PlixSpace.s9, // one headline-small line
              child: OverflowBox(
                maxWidth: PlixSpace.s11,
                maxHeight: PlixSpace.s11,
                child: Semantics(
                  button: true,
                  label: 'Edit title',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _isEditingTitle = !_isEditingTitle),
                    child: SizedBox.square(
                      dimension: PlixSpace.s11,
                      child: Icon(_isEditingTitle ? PlixIcons.tick : PlixIcons.edit, size: PlixIcon.sm, color: _isEditingTitle ? px.ink : px.inkMuted),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: PlixSpace.s1),
        Text(PlixFormat.countNoun(_pageCount, 'page', 'pages'), style: sub),
      ],
    );
  }

  /// A grouped row that opens Plix's menu (n092) under it: label muted on the left, value semibold and a small chevron on the right.
  Widget _menuRow({required String label, required String value, required List<(String, bool, VoidCallback)> items}) {
    final px = PlixTheme.of(context);
    return LayoutBuilder(
      builder: (context, c) => MenuAnchor(
        useRootOverlay: true,
        style: MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(c.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(c.maxWidth, MediaQuery.sizeOf(context).height * 0.45)),
        ),
        alignmentOffset: const Offset(0, PlixSpace.s2),
        menuChildren: [
          for (final (text, on, run) in items)
            MenuItemButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                run();
              },
              style: MenuItemButton.styleFrom(
                foregroundColor: px.ink,
                minimumSize: Size(c.maxWidth, PlixC.menuItemHeight),
                maximumSize: Size(c.maxWidth, double.infinity),
                padding: const EdgeInsets.symmetric(horizontal: PlixC.menuItemPaddingX),
                textStyle: PlixType.bodyLarge,
                splashFactory: NoSplash.splashFactory,
              ),
              trailingIcon: on ? Icon(PlixIcons.tick, color: px.ink, size: PlixC.menuIconSize) : null,
              child: Semantics(selected: on, child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ),
        ],
        builder: (context, controller, _) => Semantics(
          button: true,
          expanded: controller.isOpen,
          label: label,
          value: value,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.isOpen ? controller.close() : controller.open(),
            child: _rowShell(
              px,
              label: label,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(value, textAlign: TextAlign.end, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: PlixType.titleSmall.fontWeight)),
                  ),
                  const SizedBox(width: PlixSpace.s2),
                  Icon(PlixIcons.chev, size: PlixIcon.sm, color: px.inkMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// .s21-row: at least 56 tall, 12 in on the left and 8 on the right, body-medium.
  Widget _rowShell(PlixThemeData px, {required String label, required Widget child}) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixSpace.s12),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(PlixSpace.s5, PlixSpace.s3, PlixSpace.s4, PlixSpace.s3),
          child: Row(
            children: [
              Text(label, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              const SizedBox(width: PlixSpace.s4),
              Expanded(child: Align(alignment: AlignmentDirectional.centerEnd, child: child)),
            ],
          ),
        ),
      );

  /// Course (Mikky n086): typed, not picked; an ink ring while it's being typed in.
  Widget _courseRow(PlixThemeData px) => _CourseRowMarker(
        child: ListenableBuilder(
          listenable: _courseFocusNode,
          builder: (context, _) => DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PlixRadius.card),
              border: _courseFocusNode.hasFocus
                  ? Border.all(color: px.ink, width: PlixC.inputFocusedBorderWidth, strokeAlign: BorderSide.strokeAlignInside)
                  : null,
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _courseFocusNode.requestFocus,
              child: _rowShell(
                px,
                label: 'Course',
                child: TextField(
                  controller: _courseController,
                  focusNode: _courseFocusNode,
                  textAlign: TextAlign.end,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: PlixType.titleSmall.fontWeight),
                  cursorColor: px.ink,
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Enter course name',
                    hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  /// Quality: the DS segmented control (Mikky, 2026-11-30), half the row so it sits on the right like the design's.
  Widget _qualityRow(PlixThemeData px) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixSpace.s12),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(PlixSpace.s5, PlixSpace.s3, PlixSpace.s4, PlixSpace.s3),
          child: Row(
            children: [
              Expanded(child: Text('Quality', style: PlixType.bodyMedium.copyWith(color: px.inkMuted))),
              Expanded(
                flex: 2,
                child: PlixSegmented<_SaveQuality>(
                  segments: const [
                    PlixSegment(value: _SaveQuality.standard, label: 'Standard'),
                    PlixSegment(value: _SaveQuality.textMode, label: 'Text mode'),
                  ],
                  selected: _quality,
                  onChanged: (q) => setState(() => _quality = q),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Marks the Course row so no hairline is drawn above it (Folder and Course are one group in the design).
class _CourseRowMarker extends StatelessWidget {
  const _CourseRowMarker({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
