import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

/// S21 · Save Sheet (Save scanned pages)
class S21SaveSheet extends StatefulWidget {
  const S21SaveSheet({super.key, required this.session, this.pageCount = 3});

  final AppSession session;
  final int pageCount;

  @override
  State<S21SaveSheet> createState() => _S21SaveSheetState();
}

class _S21SaveSheetState extends State<S21SaveSheet> {
  bool _createNew = true;
  final TextEditingController _titleController = TextEditingController();
  String? _selectedExistingDocId;
  String _selectedSubject = 'Mathematics';

  @override
  void initState() {
    super.initState();
    _titleController.text = 'MTH 101 Lecture Notes';
    if (widget.session.documents.isNotEmpty) {
      _selectedExistingDocId = widget.session.documents.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (_createNew) {
      final title = _titleController.text.trim();
      if (title.isEmpty) return;

      final docId = 'doc_${DateTime.now().millisecondsSinceEpoch}';
      final newDoc = PlixDocument(
        id: docId,
        title: title,
        pages: widget.pageCount,
        mb: double.parse((widget.pageCount * 0.18).toStringAsFixed(1)),
        updatedAt: DateTime.now(),
        subject: _selectedSubject,
        courseCode: title.contains(' ') ? title.split(' ').take(2).join(' ') : 'NOTE',
        sessions: [
          ClassSession(date: DateTime.now(), pageCount: widget.pageCount),
        ],
      );

      widget.session.addDocument(newDoc);
      context.pop();
      context.push('/library/doc/$docId');
    } else {
      if (_selectedExistingDocId != null) {
        widget.session.addPagesToDocument(_selectedExistingDocId!, widget.pageCount);
        context.pop();
        context.push('/library/doc/$_selectedExistingDocId');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final docs = widget.session.documents;

    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: px.inkMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Save ${widget.pageCount} ${widget.pageCount == 1 ? "page" : "pages"}',
            style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),

          // Segmented Switch: New Notebook vs Add to Notebook
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('New document')),
                  selected: _createNew,
                  onSelected: (_) => setState(() => _createNew = true),
                  selectedColor: px.primaryContainer,
                  labelStyle: TextStyle(
                    color: _createNew ? px.primary : px.ink,
                    fontWeight: _createNew ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Add to existing')),
                  selected: !_createNew,
                  onSelected: docs.isEmpty ? null : (_) => setState(() => _createNew = false),
                  selectedColor: px.primaryContainer,
                  labelStyle: TextStyle(
                    color: !_createNew ? px.primary : px.ink,
                    fontWeight: !_createNew ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_createNew) ...[
            Text('Document title', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'e.g. MTH 101 Calculus notes',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),

            Text('Subject', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedSubject,
              items: const [
                DropdownMenuItem(value: 'Mathematics', child: Text('Mathematics')),
                DropdownMenuItem(value: 'Chemistry', child: Text('Chemistry')),
                DropdownMenuItem(value: 'Physics', child: Text('Physics')),
                DropdownMenuItem(value: 'Biology', child: Text('Biology')),
                DropdownMenuItem(value: 'Computer Science', child: Text('Computer Science')),
                DropdownMenuItem(value: 'Economics', child: Text('Economics')),
                DropdownMenuItem(value: 'English', child: Text('English')),
              ],
              onChanged: (val) => setState(() => _selectedSubject = val ?? 'Mathematics'),
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ] else ...[
            Text('Select notebook', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 180),
              decoration: BoxDecoration(
                border: Border.all(color: px.hairline),
                borderRadius: BorderRadius.circular(PlixRadius.small),
              ),
              child: RadioGroup<String>(
                groupValue: _selectedExistingDocId,
                onChanged: (val) => setState(() => _selectedExistingDocId = val),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final d = docs[index];
                    return RadioListTile<String>(
                      title: Text(d.title),
                      subtitle: Text('${d.pages} pages currently'),
                      value: d.id,
                      activeColor: px.primary,
                    );
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: _onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: px.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
            ),
            child: Text(
              _createNew ? 'Save new document' : 'Add pages to notebook',
              style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
