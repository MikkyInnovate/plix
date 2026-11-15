import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/supabase_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

/// S40 · Publish to Community Sheet
class S40PublishSheet extends StatefulWidget {
  const S40PublishSheet({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S40PublishSheet> createState() => _S40PublishSheetState();
}

class _S40PublishSheetState extends State<S40PublishSheet> {
  final TextEditingController _courseCodeController = TextEditingController();
  String _selectedType = 'Lecture notes';
  String _selectedLevel = '100 level';
  String _selectedYear = '2026';
  bool _licenceAgreed = false;
  bool _publishing = false;

  final List<String> _types = const [
    'Past questions',
    'Lecture notes',
    'Study materials',
    'Textbook',
  ];

  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {
      return widget.session.documents.isNotEmpty ? widget.session.documents.first : null;
    }
  }

  @override
  void initState() {
    super.initState();
    final doc = _findDoc();
    if (doc != null && doc.courseCode.isNotEmpty) {
      _courseCodeController.text = doc.courseCode;
    } else {
      _courseCodeController.text = 'MTH 101';
    }
  }

  @override
  void dispose() {
    _courseCodeController.dispose();
    super.dispose();
  }

  void _onPublish(PlixDocument doc) async {
    if (!_licenceAgreed) return;
    setState(() => _publishing = true);

    final code = _courseCodeController.text.trim();
    final uni = widget.session.chosenUniversity.isNotEmpty ? widget.session.chosenUniversity : 'UNILAG';

    // Update in Supabase
    await SupabaseService.publishResource(
      title: doc.title,
      type: _selectedType,
      courseCode: code,
      university: uni,
      pageCount: doc.pages,
    );

    // Update locally in session
    widget.session.publishDocument(doc.id, type: _selectedType, courseCode: code);

    if (mounted) {
      context.pop();
      context.push('/published/${doc.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final doc = _findDoc();

    if (doc == null) {
      return Container(padding: const EdgeInsets.all(20), child: const Text('Document not found'));
    }

    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      child: SingleChildScrollView(
        child: Column(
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

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Publish to community',
                  style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  icon: Icon(PhosphorIconsRegular.x, color: px.ink),
                  onPressed: () => context.pop(),
                ),
              ],
            ),
            Text(
              'Share ${doc.title} (${doc.pages} pages) with classmates for free. No account needed to read it.',
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 20),

            // Type chips
            Text('Type', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _types.map((t) {
                final isSelected = _selectedType == t;
                return ChoiceChip(
                  label: Text(t),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedType = t),
                  selectedColor: px.primaryContainer,
                  labelStyle: TextStyle(
                    color: isSelected ? px.primary : px.ink,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Course Code
            Text('Course code', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 6),
            TextField(
              controller: _courseCodeController,
              decoration: InputDecoration(
                hintText: 'e.g. MTH 101',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),

            // Level & Year
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Level', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedLevel,
                        items: const [
                          DropdownMenuItem(value: '100 level', child: Text('100 level')),
                          DropdownMenuItem(value: '200 level', child: Text('200 level')),
                          DropdownMenuItem(value: '300 level', child: Text('300 level')),
                          DropdownMenuItem(value: '400 level', child: Text('400 level')),
                          DropdownMenuItem(value: '500 level', child: Text('500 level')),
                        ],
                        onChanged: (v) => setState(() => _selectedLevel = v ?? '100 level'),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Year', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedYear,
                        items: const [
                          DropdownMenuItem(value: '2026', child: Text('2026')),
                          DropdownMenuItem(value: '2025', child: Text('2025')),
                          DropdownMenuItem(value: '2024', child: Text('2024')),
                          DropdownMenuItem(value: '2023', child: Text('2023')),
                        ],
                        onChanged: (v) => setState(() => _selectedYear = v ?? '2026'),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Licence Checkbox
            CheckboxListTile(
              value: _licenceAgreed,
              onChanged: (val) => setState(() => _licenceAgreed = val ?? false),
              title: Text(
                'I own these study notes or have permission to share them for free with classmates.',
                style: PlixType.bodySmall.copyWith(color: px.ink),
              ),
              activeColor: px.primary,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: _licenceAgreed && !_publishing ? () => _onPublish(doc) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: px.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
              ),
              child: _publishing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Text('Publish now'),
            ),
          ],
        ),
      ),
    );
  }
}
