import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/capture_draft.dart';
import '../../core/services/capture_service.dart';
import '../../core/services/image_compressor.dart';
import '../../core/services/library_store.dart';
import '../../core/services/pdf_engine_impl.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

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
  _SaveQuality _quality = _SaveQuality.textMode;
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
    final draft = _draft;
    if (!_saved && draft != null) {
      if (identical(widget.session.pendingCapture, draft)) widget.session.pendingCapture = null;
      _capture.discard(draft);
    }
    _titleController.dispose();
    _courseController.dispose();
    _courseFocusNode.dispose();
    super.dispose();
  }

  static double _mb(int bytes) => double.parse((bytes / 1000000).toStringAsFixed(2));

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

    PlixDocument? target;
    try {
      if (_createNew || _selectedExistingDocId == null) {
        // ○ New document
        final docId = 'doc_${now.millisecondsSinceEpoch}';
        final saved = await _capture.saveAsNew(draft, docId, quality);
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
        _markSaved();
        _openDocument(docId, messenger, saved.addedPages, title, onUndo: () => widget.session.deleteDocument(docId));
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
        final saved = await _capture.appendTo(draft, before.id, pdfPath, quality);
        widget.session.updateDocument(before.copyWith(
          pages: saved.totalPages,
          mb: _mb(saved.sizeBytes),
          updatedAt: now,
          sessions: [ClassSession(date: now, pageCount: saved.addedPages), ...before.sessions],
        ));
        _markSaved();
        _openDocument(
          before.id,
          messenger,
          saved.addedPages,
          before.title,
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
      messenger.showSnackBar(SnackBar(
        content: Text('${target?.title ?? 'That document'} can’t take $_pageCount more pages. A document holds up to 300. Save as a new document instead.'),
      ));
    } on FileSystemException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final full = e.osError?.errorCode == 28; // ENOSPC
      messenger.showSnackBar(SnackBar(
        content: Text(full
            ? 'Your phone is full. Free up space and try again. Nothing was lost.'
            : 'We couldn’t save that. Try again. Nothing was lost.'),
      ));
    } catch (e) {
      debugPrint('S21 save failed: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text('We couldn’t save that. Try again. Nothing was lost.')));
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
    ScaffoldMessengerState messenger,
    int added,
    String title, {
    required FutureOr<void> Function() onUndo,
    FutureOr<void> Function()? onKept,
  }) {
    if (!mounted) return;
    context.go('/library/doc/$docId');
    messenger
        .showSnackBar(SnackBar(
          content: Text('Added $added ${added == 1 ? 'page' : 'pages'} to $title'),
          action: SnackBarAction(label: 'Undo', onPressed: () => onUndo()),
          duration: const Duration(seconds: 6),
        ))
        .closed
        .then((reason) {
      if (reason != SnackBarClosedReason.action) onKept?.call();
    });
  }

  void _showSaveToPicker() {
    final docs = _ownDocs;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Save to',
                    style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: const Icon(PhosphorIconsRegular.filePlus, size: 22),
                  title: const Text('New document', style: TextStyle(fontWeight: FontWeight.w600)),
                  trailing: _createNew ? Icon(PhosphorIconsRegular.check, color: Theme.of(context).primaryColor) : null,
                  onTap: () {
                    setState(() => _createNew = true);
                    Navigator.of(ctx).pop();
                  },
                ),
                if (docs.isNotEmpty) const Divider(height: 1),
                if (docs.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final d = docs[index];
                        final isSelected = !_createNew && _selectedExistingDocId == d.id;
                        return ListTile(
                          leading: const Icon(PhosphorIconsRegular.notebook, size: 22),
                          title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${d.pages} pages · ${d.courseCode}'),
                          trailing: isSelected ? Icon(PhosphorIconsRegular.check, color: Theme.of(context).primaryColor) : null,
                          onTap: () {
                            setState(() {
                              _createNew = false;
                              _selectedExistingDocId = d.id;
                            });
                            Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFolderPicker() {
    final folders = widget.session.folders;
    final controller = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Select folder',
                      style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(PhosphorIconsRegular.folderDashed, size: 22),
                      title: const Text('None (No folder)'),
                      trailing: _selectedFolder == null ? Icon(PhosphorIconsRegular.check, color: Theme.of(context).primaryColor) : null,
                      onTap: () {
                        setState(() => _selectedFolder = null);
                        Navigator.of(ctx).pop();
                      },
                    ),
                    const Divider(height: 1),
                    if (folders.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: folders.length,
                          itemBuilder: (context, i) {
                            final f = folders[i];
                            final isSel = _selectedFolder == f.name;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(PhosphorIconsRegular.folder, size: 22),
                              title: Text(f.name),
                              trailing: isSel ? Icon(PhosphorIconsRegular.check, color: Theme.of(context).primaryColor) : null,
                              onTap: () {
                                setState(() => _selectedFolder = f.name);
                                Navigator.of(ctx).pop();
                              },
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: controller,
                            decoration: InputDecoration(
                              hintText: 'New folder name...',
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            final name = controller.text.trim();
                            if (name.isNotEmpty) {
                              widget.session.addFolder(name);
                              setState(() => _selectedFolder = name);
                              Navigator.of(ctx).pop();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E1E1E),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Create'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showLevelPicker() {
    const levels = ['100 Level', '200 Level', '300 Level', '400 Level', '500 Level', 'Postgraduate'];
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Select student level',
                    style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                for (final lvl in levels)
                  ListTile(
                    title: Text(lvl, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: _selectedLevel == lvl ? Icon(PhosphorIconsRegular.check, color: Theme.of(context).primaryColor) : null,
                    onTap: () {
                      setState(() => _selectedLevel = lvl);
                      Navigator.of(ctx).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cardBg = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF222224) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF141416) : const Color(0xFFF7F7F9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top drag pill handle
              Container(
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: px.inkMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 16),

              // 1. Page Fan Preview with Badge
              _buildPageFanPreview(px),
              const SizedBox(height: 16),

              // 2. Title and Edit Pencil
              _buildTitleSection(px),
              const SizedBox(height: 4),

              // 3. Subtitle (Page count)
              Text(
                '$_pageCount ${_pageCount == 1 ? "page" : "pages"}',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 20),

              // 4. White Grouped Settings Card
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: px.hairline, width: 0.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Row 1: Save to
                    _buildSettingsRow(
                      label: 'Save to',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _createNew
                                ? 'New document'
                                : (_selectedExistingDocId != null
                                    ? (widget.session.documents.cast<PlixDocument?>().firstWhere(
                                            (d) => d?.id == _selectedExistingDocId,
                                            orElse: () => null,
                                          )?.title ??
                                          'Existing doc')
                                    : 'Existing doc'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: px.ink,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                        ],
                      ),
                      onTap: _showSaveToPicker,
                    ),
                    const Divider(height: 1, thickness: 0.6),

                    // Row 2: Folder
                    _buildSettingsRow(
                      label: 'Folder',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedFolder ?? 'None',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _selectedFolder != null ? px.ink : px.inkMuted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                        ],
                      ),
                      onTap: _showFolderPicker,
                    ),
                    const Divider(height: 1, thickness: 0.6),

                    // Row 3: Course
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          const Text(
                            'Course',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: _courseController,
                              focusNode: _courseFocusNode,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: px.ink,
                              ),
                              cursorColor: px.ink,
                              decoration: InputDecoration(
                                hintText: 'Enter course name',
                                hintStyle: TextStyle(
                                  color: px.inkMuted.withValues(alpha: 0.6),
                                  fontWeight: FontWeight.normal,
                                  fontSize: 15,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                filled: false,
                                fillColor: Colors.transparent,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, thickness: 0.6),

                    // Row 4: Level
                    _buildSettingsRow(
                      label: 'Level',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _selectedLevel,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: px.ink,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                        ],
                      ),
                      onTap: _showLevelPicker,
                    ),
                    if (_showQuality) const Divider(height: 1, thickness: 0.6),

                    // Row 5: Quality
                    if (_showQuality) Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Quality',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: px.ink,
                            ),
                          ),
                          // Segmented capsule: [ Standard ] [ Text mode ]
                          Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF323236)
                                  : const Color(0xFFF1F1F4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.all(3),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildQualityOption(
                                  label: 'Standard',
                                  selected: _quality == _SaveQuality.standard,
                                  onTap: () => setState(() => _quality = _SaveQuality.standard),
                                ),
                                _buildQualityOption(
                                  label: 'Text mode',
                                  selected: _quality == _SaveQuality.textMode,
                                  onTap: () => setState(() => _quality = _SaveQuality.textMode),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Subtitle under quality card
              if (_showQuality) Padding(
                padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _quality == _SaveQuality.textMode
                        ? 'Smaller, high-contrast pages.'
                        : 'Standard color and natural paper tones.',
                    style: TextStyle(
                      fontSize: 13,
                      color: px.inkMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 5. Big Black Pill Save Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving || _draft == null ? null : _onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1E1E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleSection(PlixThemeData px) {
    if (_isEditingTitle) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: TextField(
              controller: _titleController,
              autofocus: true,
              textAlign: TextAlign.center,
              style: PlixType.headlineSmall.copyWith(
                fontWeight: FontWeight.w800,
                color: px.ink,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              onSubmitted: (_) => setState(() => _isEditingTitle = false),
            ),
          ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.check, color: px.primary),
            onPressed: () => setState(() => _isEditingTitle = false),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: () => setState(() => _isEditingTitle = true),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              _titleController.text.isNotEmpty ? _titleController.text : 'Notes, ${_formatCurrentDate()}',
              style: PlixType.headlineSmall.copyWith(
                fontWeight: FontWeight.w800,
                color: px.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Icon(PhosphorIconsRegular.pencilSimple, size: 20, color: px.ink),
        ],
      ),
    );
  }

  Widget _buildSettingsRow({
    required String label,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildQualityOption({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1E1E1E) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildPageFanPreview(PlixThemeData px) {
    return SizedBox(
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Left Card (rotated -7 deg)
          Transform.translate(
            offset: const Offset(-24, 6),
            child: Transform.rotate(
              angle: -0.12,
              child: _buildNotebookPageCard(px, isCenter: false),
            ),
          ),

          // Right Card (rotated +7 deg)
          Transform.translate(
            offset: const Offset(24, 6),
            child: Transform.rotate(
              angle: 0.12,
              child: _buildNotebookPageCard(px, isCenter: false),
            ),
          ),

          // Center Card (straight, in front)
          Transform.translate(
            offset: const Offset(0, 0),
            child: _buildNotebookPageCard(px, isCenter: true),
          ),
        ],
      ),
    );
  }

  Widget _buildNotebookPageCard(PlixThemeData px, {required bool isCenter}) {
    return Container(
      width: 140,
      height: 165,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E5E8), width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isCenter ? 0.08 : 0.04),
            blurRadius: isCenter ? 12 : 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Red vertical margin line on left
          Positioned(
            left: 14,
            top: 0,
            bottom: 0,
            child: Container(width: 1, color: const Color(0xFFF28B82)),
          ),

          // Generic lined paper with simulated text content
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: ClipRect(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top generic title highlight / bar
                  Container(
                    height: 6,
                    width: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Simulated written lines on ruled paper
                  for (final w in [92.0, 104.0, 80.0, 96.0, 84.0, 98.0, 68.0]) ...[
                    Container(
                      height: 4,
                      width: w,
                      decoration: BoxDecoration(
                        color: const Color(0xFF94A3B8).withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(height: 0.6, color: const Color(0xFFE2ECFF)),
                    const SizedBox(height: 5),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
