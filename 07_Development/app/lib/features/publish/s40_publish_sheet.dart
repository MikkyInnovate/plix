import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/publish_fingerprint.dart';
import '../../core/services/publish_service.dart';
import '../../annotate/annotate.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_form_field.dart';
import '../../ui/plix_snack.dart';
import '../library/widgets/document_page_image.dart';
import 'moment/moment_a_sheet.dart';
import 'moment/publish_moment_kit.dart';
import 'widgets/publish_form.dart';

/// S40 · Publish to Community Sheet (FR-PUB-01..05, AC-PUB-03/04/05).
/// Snapshot → R2 (upload_url) → publish_resource. Members only (FR-ONB-06).
///
/// Update mode (FR-PUB-06): a Live or In review document that was published from this phone opens the same sheet with
/// its answers filled in and sends the existing resource_id, so the server adds a version to the same resource (same
/// link, no new point). Publish is gone from S12 once a document is Live, so the only way here for one is the S12
/// update prompt.
class S40PublishSheet extends StatefulWidget {
  const S40PublishSheet({super.key, required this.session, required this.docId, this.publisher = const PublishService()});

  final AppSession session;
  final String docId;

  /// The real service; tests and offscreen renders hand in a stand-in.
  final PublishService publisher;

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

  /// Said on the sheet itself: a snackbar would show on the screen under it.
  String? _message;
  String? _action;
  VoidCallback? _onAction;
  PublishService get _publisher => widget.publisher;

  /// Look A: the publish has landed and this sheet is now the success state ([PublishMomentSheet]).
  PublishLanding? _landing;
  final GlobalKey _frameKey = GlobalKey(), _thumbKey = GlobalKey(), _buttonKey = GlobalKey();

  // FR-PUB-04: textbooks need a licence; an open licence needs its source link.
  String? _licence; // 'own_work' | 'public_domain' | 'open_licence'
  final TextEditingController _sourceController = TextEditingController();

  final List<String> _types = const [
    'Past questions',
    'Lecture notes',
    'Study materials',
    'Textbook',
  ];

  /// FR-PUB-06: set when this sheet updates the published version rather than publishing a new one.
  PublishRecord? _updating;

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
    restorePublishMomentLook();
    final doc = _findDoc();
    // 'NOTE' is the Library's placeholder for "no course" (S21).
    if (doc != null && doc.courseCode.isNotEmpty && doc.courseCode != 'NOTE') {
      _courseCodeController.text = doc.courseCode;
    }
    final level = RegExp(r'\d00').firstMatch(doc?.level ?? widget.session.chosenLevel)?.group(0);
    if (level != null) _selectedLevel = '$level level';

    final rec = doc == null ? null : widget.session.publishRecord(doc.id);
    if (rec != null && (doc!.status == 'live' || doc.status == 'review')) {
      _updating = rec;
      if (rec.type != null && _types.contains(rec.type)) _selectedType = rec.type!;
      if (rec.courseCode case final c? when c.isNotEmpty) _courseCodeController.text = c;
      if (rec.level != null && _levels.contains(rec.level)) _selectedLevel = rec.level!;
      if (rec.year != null && _years.contains(rec.year)) _selectedYear = rec.year!;
      if (_licenceLabels.containsKey(rec.licence)) _licence = rec.licence;
      if (rec.sourceUrl case final u?) _sourceController.text = u;
      _backfill(rec);
    }
  }

  /// Update is always prefilled: an answer this phone's record doesn't hold (a record kept before it held the answers,
  /// or the doc's own course code lost) comes from the live resource row, read-only. Only fields still as they opened
  /// are filled, so nothing the student has started changing is overwritten.
  Future<void> _backfill(PublishRecord rec) async {
    final hasCode = _courseCodeController.text.trim().isNotEmpty;
    if (hasCode && rec.type != null && rec.level != null && rec.year != null) return;
    final opened = (type: _selectedType, code: _courseCodeController.text, level: _selectedLevel, year: _selectedYear);
    final row = await _publisher.publishedAnswers(rec.resourceId);
    if (row == null || !mounted || _publishing) return;
    annotateLog('publish update backfill: code ${row.courseCode == null ? 'none' : 'yes'}');
    final t = row.type, c = row.courseCode, l = row.level, y = row.year;
    setState(() {
      if (rec.type == null && _selectedType == opened.type && t != null && _types.contains(t)) _selectedType = t;
      if (opened.code.trim().isEmpty && _courseCodeController.text == opened.code && c != null && c.isNotEmpty) {
        _courseCodeController.text = c;
      }
      if (rec.level == null && _selectedLevel == opened.level && l != null && _levels.contains(l)) _selectedLevel = l;
      if (rec.year == null && _selectedYear == opened.year && y != null && _years.contains(y)) _selectedYear = y;
    });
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
    if (_publishing) return;
    void say(String text, {String? action, VoidCallback? onAction}) {
      annotateLog('publish said: $text');
      if (!mounted) return;
      setState(() {
        _message = text;
        _action = action;
        _onAction = onAction;
      });
    }

    if (!_licenceAgreed) return say('Tick the box above first.');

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

    if (widget.session.chosenInstitutionId.isEmpty) {
      return say('Pick your university in Me first, so this is shared with your school.');
    }
    setState(() {
      _publishing = true;
      _progress = 0;
      _message = null;
    });
    final code = _courseCodeController.text.trim();
    final updating = _updating;
    final messenger = ScaffoldMessenger.maybeOf(context);
    // FR-PUB-06: the file as it is published, so S12 can tell when it changes afterwards.
    final fingerprint = await PublishFingerprint.read(pdfPath);
    if (!mounted) return;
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
      resourceId: updating?.resourceId,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    annotateLog('publish ${result.outcome.name} ${result.detail ?? ''}');
    if (!mounted) return;
    setState(() => _publishing = false);

    switch (result.outcome) {
      case PublishOutcome.live:
      case PublishOutcome.inReview:
        final resourceId = result.resourceId ?? updating?.resourceId;
        final live = result.outcome == PublishOutcome.live;
        if (updating == null) primePublishMoment(doc.id); // look C: the S12 chip waits to arrive
        widget.session.publishDocument(
          doc.id,
          type: _selectedType,
          courseCode: code,
          status: live ? 'live' : 'review',
          resourceId: resourceId,
          record: resourceId == null || fingerprint == null
              ? null
              : PublishRecord(
                  resourceId: resourceId,
                  published: fingerprint,
                  type: _selectedType,
                  courseCode: code,
                  level: _selectedLevel,
                  year: _selectedYear,
                  licence: _selectedType == 'Textbook' ? _licence : null,
                  sourceUrl: _selectedType == 'Textbook' && _licence == 'open_licence' ? _sourceController.text.trim() : null,
                ),
        );
        if (updating != null) {
          // Same resource, same link: no celebration, just the word that it's done.
          context.pop();
          if (messenger != null) showPlixSnackOn(messenger, 'Published version updated.');
        } else {
          _land(doc.id, live: live);
        }
      case PublishOutcome.nearDuplicate:
        final go = await showPlixConfirmDialog(
          context,
          title: 'Something like this is already shared',
          body: 'Same course and a similar title. Publish yours anyway?',
          confirmLabel: 'Publish anyway',
          cancelLabel: 'Cancel',
        );
        if (go && mounted) await _onPublish(doc, ackNearDuplicate: true);
      case PublishOutcome.duplicate:
        say(
          'Someone already shared this.',
          action: result.existingResourceId == null ? null : 'View it',
          onAction: () => context.push('/explore/r/${result.existingResourceId}'),
        );
      case PublishOutcome.alreadyPublished:
        say('You’ve already published this.');
      case PublishOutcome.notAllowed:
        say(updating != null
            ? 'We couldn’t update the published version. Nothing was lost.'
            : 'That didn’t publish. Try again. Nothing was lost.');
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

  /// The publish moment on trial ([publishMomentLook]). A stays in this sheet and becomes the success state; B and C
  /// close it first.
  void _land(String docId, {required bool live}) {
    final first = isFirstLivePublish(widget.session, docId);
    if (publishMomentLook.value == PublishMomentLook.a) {
      FocusScope.of(context).unfocus();
      final root = _frameKey.currentContext?.findRenderObject() as RenderBox?;
      Rect? at(GlobalKey k) {
        final box = k.currentContext?.findRenderObject() as RenderBox?;
        if (root == null || box == null || !box.hasSize) return null;
        return box.localToGlobal(Offset.zero, ancestor: root) & box.size;
      }

      setState(() => _landing = PublishLanding(docId: docId, live: live, first: first, thumbFrom: at(_thumbKey), buttonFrom: at(_buttonKey)));
      return;
    }
    final nav = Navigator.of(context, rootNavigator: true);
    final router = GoRouter.of(context);
    context.pop();
    landPublishMoment(nav: nav, router: router, session: widget.session, landing: PublishLanding(docId: docId, live: live, first: first));
  }

  /// Course code missing on Past questions: the field itself says so (S40 v=missing), and the sheet scrolls to it.
  bool _codeMissing = false;
  final GlobalKey _codeKey = GlobalKey();

  static const _levels = ['100 level', '200 level', '300 level', '400 level', '500 level'];
  static const _years = ['2026', '2025', '2024', '2023', '2022'];

  // Design order and words (S40 v=textbook): Open licence, like CC BY · Public domain · I wrote it.
  static const _licenceLabels = {
    'open_licence': 'Open licence, like CC BY',
    'public_domain': 'Public domain',
    'own_work': 'I wrote it',
  };

  void _tryPublish(PlixDocument doc) {
    if (_licenceAgreed && _selectedType == 'Past questions' && _courseCodeController.text.trim().length < 2) {
      setState(() {
        _codeMissing = true;
        _message = null;
      });
      final ctx = _codeKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, duration: PlixMotion.tabSwitch.duration, curve: PlixMotion.tabSwitch.curve, alignment: 0.3);
      return;
    }
    _onPublish(doc);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final doc = _findDoc();
    if (doc == null) return const PlixSheetFrame(title: 'Document not found', children: []);
    final busy = _publishing;
    final pq = _selectedType == 'Past questions';
    final tb = _selectedType == 'Textbook';
    final thumbW = PlixSpace.s12 + PlixSpace.s2; // s1.css .s1-pubdoc: 60 wide

    final updating = _updating != null;
    final landed = _landing;
    final form = PlixSheetFrame(
      key: _frameKey,
      title: updating ? 'Update published version' : 'Publish to community',
      onClose: busy ? null : () => context.pop(),
      foot: [
        PubCheckRow(
          label: 'I made this, or I have the right to share it.',
          value: _licenceAgreed,
          onChanged: busy
              ? null
              : (v) => setState(() {
                    _licenceAgreed = v;
                    _message = null;
                  }),
        ),
        if (_message case final text?) ...[
          const SizedBox(height: PlixSpace.s2),
          Semantics(
            liveRegion: true,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: text),
                if (_action case final a?) ...[
                  const TextSpan(text: ' '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: GestureDetector(
                      onTap: _onAction,
                      child: Text(a, style: PlixType.bodySmall.copyWith(color: px.link, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ]),
              textAlign: TextAlign.center,
              style: PlixType.bodySmall.copyWith(color: px.inkMuted), // s1.css .s1-reason
            ),
          ),
        ],
        const SizedBox(height: PlixSpace.s4),
        // Look A: once landed, the button is the flight that becomes the Live chip.
        Opacity(
          opacity: landed == null ? 1 : 0,
          child: PlixSheetButton(
          key: _buttonKey,
          label: updating ? 'Update' : 'Publish',
          onTap: busy ? null : () => _tryPublish(doc),
          child: busy
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: PlixC.buttonIconSize,
                      child: CircularProgressIndicator(
                        strokeWidth: PlixC.checkboxBorderWidth,
                        color: px.inkMuted,
                        value: _progress > 0 && _progress < 1 ? _progress : null,
                      ),
                    ),
                    const SizedBox(width: PlixC.buttonGap),
                    Text(updating
                        ? (_progress > 0 && _progress < 1 ? 'Updating ${(_progress * 100).round()}%' : 'Updating…')
                        : (_progress > 0 && _progress < 1 ? 'Publishing ${(_progress * 100).round()}%' : 'Publishing…')),
                  ],
                )
              : null,
          ),
        ),
      ],
      children: [
        // The document (s1-pubdoc): first page 60 wide with its hairline, title and size beside it.
        Row(
          children: [
            Opacity(
              opacity: landed == null ? 1 : 0,
              child: Container(
              key: _thumbKey,
              width: thumbW,
              height: thumbW * PlixC.cardThumbnailRatio,
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                border: Border.all(color: px.lineStrong, width: PlixC.inputBorderWidth, strokeAlign: BorderSide.strokeAlignOutside),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                child: DocumentPageImage(docId: doc.id, page: 0),
              ),
            ),
            ),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                  const SizedBox(height: PlixSpace.s1),
                  Text(
                    '${doc.mb} MB · ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}',
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: PlixSpace.s5),
        PubNote(
          PlixIcons.info,
          updating
              ? 'This replaces the public copy with the document as it is now. The link stays the same.'
              : 'Publishing shares a snapshot. Later changes stay private.',
        ),
        const SizedBox(height: PlixSpace.s7),

        // Type: labelled like the fields below, the chips' visual edge the same 6 under it (each chip carries 4 of
        // its 48 dp target above it); chips 8 apart both ways.
        Semantics(header: true, child: const PlixFieldLabel('Type')),
        const SizedBox(height: plixFieldLabelGap - (PlixC.chipTouchTarget - PlixC.chipHeight - PlixSpace.s4) / 2),
        Wrap(
          spacing: PlixSpace.s4,
          children: [
            for (final t in _types)
              PubChip(
                label: t,
                selected: _selectedType == t,
                onTap: busy
                    ? null
                    : () => setState(() {
                          _selectedType = t;
                          _codeMissing = false;
                          _message = null;
                        }),
              ),
          ],
        ),
        const SizedBox(height: PlixSpace.s7),

        // The form (s1-form): 20 between fields.
        KeyedSubtree(
          key: _codeKey,
          child: PlixFormTextField(
            label: 'Course code',
            controller: _courseCodeController,
            hint: 'For example, MTH 101',
            required: pq,
            enabled: !busy,
            capitalization: TextCapitalization.characters,
            autocorrect: false,
            errorText: _codeMissing && pq ? 'Add a course code so people can find this.' : null,
            onChanged: (_) {
              if (_codeMissing) setState(() => _codeMissing = false);
            },
          ),
        ),
        const SizedBox(height: PlixSpace.s7),
        PlixFormStaticField(
          label: 'University',
          required: pq,
          value: widget.session.chosenUniversity,
          placeholder: 'Pick your university in Me',
          helper: 'Change it in Me.',
        ),
        const SizedBox(height: PlixSpace.s7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: PlixFormPickField(
                label: 'Level',
                value: _levels.contains(_selectedLevel) ? _selectedLevel : _levels.first,
                options: _levels,
                onChanged: busy ? null : (v) => setState(() => _selectedLevel = v),
              ),
            ),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: PlixFormPickField(
                label: 'Year',
                value: _years.contains(_selectedYear) ? _selectedYear : _years.first,
                options: _years,
                onChanged: busy ? null : (v) => setState(() => _selectedYear = v),
              ),
            ),
          ],
        ),
        if (tb) ...[
          const SizedBox(height: PlixSpace.s7),
          Semantics(header: true, child: const PlixFieldLabel('Licence', required: true)),
          const SizedBox(height: PlixSpace.s2),
          for (final e in _licenceLabels.entries)
            PubCheckRow(
              radio: true,
              label: e.value,
              value: _licence == e.key,
              onChanged: busy
                  ? null
                  : (_) => setState(() {
                        _licence = e.key;
                        _message = null;
                      }),
            ),
          if (_licence == 'open_licence') ...[
            const SizedBox(height: PlixSpace.s5),
            PlixFormTextField(
              label: 'Source link',
              controller: _sourceController,
              hint: 'https://',
              required: true,
              enabled: !busy,
              keyboardType: TextInputType.url,
              autocorrect: false,
              helper: 'Where the open version lives.',
            ),
          ],
        ],
        const SizedBox(height: PlixSpace.s7),
        const PubNote(PlixIcons.info, 'Check for phone numbers, matric numbers and grades before you publish.'),
        const SizedBox(height: PlixSpace.s7),
      ],
    );
    if (landed == null) return form;
    return PublishMomentSheet(session: widget.session, landing: landed, router: GoRouter.of(context), behind: form);
  }
}
