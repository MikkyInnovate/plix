import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/publish_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

/// S40 · Publish to Community Sheet (FR-PUB-01..05, AC-PUB-03/04/05).
/// Snapshot → R2 (upload_url) → publish_resource. Members only (FR-ONB-06).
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
  double _progress = 0;
  final PublishService _publisher = const PublishService();

  // FR-PUB-04: textbooks need a licence; an open licence needs its source link.
  String? _licence; // 'own_work' | 'public_domain' | 'open_licence'
  final TextEditingController _sourceController = TextEditingController();
  static const _licences = {
    'own_work': 'My own work',
    'public_domain': 'Public domain',
    'open_licence': 'Open licence',
  };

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
    // 'NOTE' is the Library's placeholder for "no course" (S21).
    if (doc != null && doc.courseCode.isNotEmpty && doc.courseCode != 'NOTE') {
      _courseCodeController.text = doc.courseCode;
    }
    final level = RegExp(r'\d00').firstMatch(doc?.level ?? widget.session.chosenLevel)?.group(0);
    if (level != null) _selectedLevel = '$level level';
  }

  @override
  void dispose() {
    _courseCodeController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  String? _blocker() {
    final code = _courseCodeController.text.trim();
    if (_selectedType == 'Past questions' && code.length < 2) {
      return 'Past questions need a course code.'; // FR-PUB-03, AC-PUB-03
    }
    if (_selectedType == 'Textbook') {
      if (_licence == null) return 'Pick the licence for this textbook.'; // FR-PUB-04
      if (_licence == 'open_licence' && !_sourceController.text.trim().startsWith('https://')) {
        return 'Add the https:// link to where the open licence is shown.';
      }
    }
    return null;
  }

  Future<void> _onPublish(PlixDocument doc, {bool ackNearDuplicate = false}) async {
    if (!_licenceAgreed || _publishing) return;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger.showSnackBar(SnackBar(content: Text(text)));

    final blocker = _blocker();
    if (blocker != null) return say(blocker);

    if (!widget.session.signedIn) {
      context.push('/sign-in?reason=publish'); // FR-ONB-06
      return;
    }
    final pdfPath = doc.pageImages.isNotEmpty ? doc.pageImages.first : null;
    if (pdfPath == null || !File(pdfPath).existsSync()) {
      return say('This document isn’t on this phone yet, so it can’t be published.');
    }

    setState(() {
      _publishing = true;
      _progress = 0;
    });
    final code = _courseCodeController.text.trim();
    final result = await _publisher.publish(
      pdfPath: pdfPath,
      title: doc.title,
      type: _selectedType,
      pageCount: doc.pages,
      courseCode: code,
      institutionId: widget.session.chosenInstitutionId,
      level: RegExp(r'\d+').firstMatch(_selectedLevel)?.group(0),
      year: int.tryParse(_selectedYear),
      licence: _selectedType == 'Textbook' ? _licence : null,
      sourceUrl: _selectedType == 'Textbook' && _licence == 'open_licence' ? _sourceController.text.trim() : null,
      ackNearDuplicate: ackNearDuplicate,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    if (!mounted) return;
    setState(() => _publishing = false);

    switch (result.outcome) {
      case PublishOutcome.live:
      case PublishOutcome.inReview:
        widget.session.publishDocument(
          doc.id,
          type: _selectedType,
          courseCode: code,
          status: result.outcome == PublishOutcome.live ? 'live' : 'review',
          resourceId: result.resourceId,
        );
        context.pop();
        context.push('/published/${doc.id}');
      case PublishOutcome.nearDuplicate:
        final go = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Something like this is already shared'),
            content: const Text('Same course and a similar title. Publish yours anyway?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Publish anyway')),
            ],
          ),
        );
        if (go == true && mounted) await _onPublish(doc, ackNearDuplicate: true);
      case PublishOutcome.duplicate:
        messenger.showSnackBar(SnackBar(
          content: const Text('Someone already shared this.'),
          action: result.existingResourceId == null
              ? null
              : SnackBarAction(label: 'View it', onPressed: () => context.push('/explore/r/${result.existingResourceId}')),
        ));
      case PublishOutcome.alreadyPublished:
        say('You’ve already published this.');
      case PublishOutcome.rateLimited:
        say('You’ve published 20 today. Try again tomorrow.'); // AC-PUB-09
      case PublishOutcome.suspended:
        say('Publishing is paused on your account.');
      case PublishOutcome.signInRequired:
        context.push('/sign-in?reason=publish');
      case PublishOutcome.tooLarge:
        say('That file is over 50 MB. Try a smaller one.');
      case PublishOutcome.damaged:
        say('We can’t open that file. Try another.');
      case PublishOutcome.offline:
        say('You’re offline. Publish again when you’re connected. Nothing was lost.');
      case PublishOutcome.failed:
        say('That didn’t publish. Try again. Nothing was lost.');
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
            if (_selectedType == 'Textbook') ...[
              const SizedBox(height: 16),
              Text('Licence', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _licences.entries.map((e) {
                  final isSelected = _licence == e.key;
                  return ChoiceChip(
                    label: Text(e.value),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _licence = e.key),
                    selectedColor: px.primaryContainer,
                    labelStyle: TextStyle(
                      color: isSelected ? px.primary : px.ink,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              if (_licence == 'open_licence') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _sourceController,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: 'https:// link to the licence',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ],
            ],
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
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                            value: _progress > 0 && _progress < 1 ? _progress : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(_progress > 0 && _progress < 1 ? 'Uploading ${(_progress * 100).round()}%' : 'Publishing'),
                      ],
                    )
                  : const Text('Publish now'),
            ),
          ],
        ),
      ),
    );
  }
}
