import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

/// S21 · Save Sheet (Save scanned or uploaded material)
/// Matches design prototype: page fan preview, editable title, grouped card
/// with Save to, Folder, Course, Level, Quality, and full-width black Save pill.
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
  });

  final AppSession session;
  final int pageCount;
  final String? initialTitle;
  final double? initialMb;
  final String? initialCourse;
  final String? initialFolder;
  final String? initialLevel;
  final String? targetDocId;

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

  @override
  void initState() {
    super.initState();
    final defaultTitle = widget.initialTitle?.isNotEmpty == true
        ? widget.initialTitle!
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
    } else if (widget.session.documents.isNotEmpty) {
      _selectedExistingDocId = widget.session.documents.first.id;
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
    _titleController.dispose();
    _courseController.dispose();
    _courseFocusNode.dispose();
    super.dispose();
  }

  void _onSave() {
    final title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'Notes, ${_formatCurrentDate()}';
    final course = _courseController.text.trim();
    final mb = widget.initialMb ?? double.parse((widget.pageCount * 0.115).toStringAsFixed(2));

    // Determine target folder name (or course folder)
    String? folderName = _selectedFolder;
    if ((folderName == null || folderName.isEmpty) && course.isNotEmpty) {
      folderName = course;
    }

    if (folderName != null && folderName.isNotEmpty) {
      final exists = widget.session.folders.any(
        (f) => f.name.toLowerCase() == folderName!.toLowerCase(),
      );
      if (!exists) {
        widget.session.addFolder(folderName);
      }
    }

    if (_createNew) {
      final docId = 'doc_${DateTime.now().millisecondsSinceEpoch}';
      final newDoc = PlixDocument(
        id: docId,
        title: title,
        pages: widget.pageCount,
        mb: mb > 0 ? mb : 0.46,
        updatedAt: DateTime.now(),
        courseCode: course.isNotEmpty ? course : 'NOTE',
        level: _selectedLevel,
        folder: folderName,
        subject: course,
        sessions: [
          ClassSession(date: DateTime.now(), pageCount: widget.pageCount),
        ],
      );

      widget.session.addDocument(newDoc);
      try {
        context.pop();
      } catch (_) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
      try {
        context.push('/library/doc/$docId');
      } catch (_) {}
    } else {
      if (_selectedExistingDocId != null) {
        widget.session.addPagesToDocument(_selectedExistingDocId!, widget.pageCount);
        try {
          context.pop();
        } catch (_) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
        try {
          context.push('/library/doc/$_selectedExistingDocId');
        } catch (_) {}
      } else {
        try {
          context.pop();
        } catch (_) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        }
      }
    }
  }

  void _showSaveToPicker() {
    final docs = widget.session.documents;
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
                '${widget.pageCount} ${widget.pageCount == 1 ? "page" : "pages"}',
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
                    _buildSettingsRow(
                      label: 'Course',
                      trailing: SizedBox(
                        width: 170,
                        child: TextField(
                          controller: _courseController,
                          focusNode: _courseFocusNode,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: px.ink,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter course name',
                            hintStyle: TextStyle(
                              color: px.inkMuted.withValues(alpha: 0.6),
                              fontWeight: FontWeight.normal,
                              fontSize: 15,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      onTap: () => _courseFocusNode.requestFocus(),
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
                    const Divider(height: 1, thickness: 0.6),

                    // Row 5: Quality
                    Padding(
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
              Padding(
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
                  onPressed: _onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1E1E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: const Text(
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
      height: 185,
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

          // Badge at bottom center of the page fan: "4 / 4"
          Positioned(
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4.5),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '${widget.pageCount} / ${widget.pageCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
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

          // Notebook lines & handwritten-style math preview
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _courseController.text.isNotEmpty ? _courseController.text : 'MTH 101',
                      style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const Text('5/11/26', style: TextStyle(fontSize: 6.5, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 2),
                const Text(
                  'Quadratic equations',
                  style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                const SizedBox(height: 4),

                // Lined paper rows with diagram preview
                for (int i = 0; i < 4; i++) ...[
                  Container(height: 0.8, color: const Color(0xFFE0ECFF)),
                  const SizedBox(height: 6),
                ],

                // Venn Diagram / Math curves
                Center(
                  child: Container(
                    height: 28,
                    width: 60,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF3B82F6), width: 0.8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF3B82F6), width: 0.8),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(-6, 0),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF3B82F6), width: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),

                for (int i = 0; i < 3; i++) ...[
                  Container(height: 0.8, color: const Color(0xFFE0ECFF)),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
