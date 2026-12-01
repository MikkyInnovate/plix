import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/document_files.dart';
import '../../core/services/send_service.dart';
import '../../core/services/activity_log.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_snack.dart';
import '../explore/widgets/resource_page_image.dart';
import '../library/widgets/document_page_image.dart';
import 'handle_lookup.dart';
import 'send_widgets.dart';

/// S42 · Send to a handle (06_Mobile_App/UI_Screens/S42-send-sheet/a-pile.html, Prototypes wire.js `sendSheet`).
/// The file, the "@" field, the people picked (up to 10), live handle matches as you type, a 140-character note, Send.
///
/// Send (sends live patch 2026-12-01): a private document is snapshotted, uploaded to R2 staging and handed to
/// `send_file`, which copies it once per recipient; a public resource is sent by reference. The server decides
/// Requests vs straight delivery, blocks, "isn't accepting files" and the 30-a-day limit; the answer never says who
/// got a Request or who blocked the sender. Success closes the sheet with S43's snackbar: "Sent to @tolu and 2 others"
/// with Unsend (UI_Screens/S43-sent). Not built: Recent (no send history yet).
class S42SendSheet extends StatefulWidget {
  const S42SendSheet({super.key, required this.session, this.docId, this.resourceId});

  final AppSession session;
  final String? docId;
  final String? resourceId;

  @override
  State<S42SendSheet> createState() => _S42SendSheetState();
}

typedef _File = ({String title, int pages, double mb, bool public});

class _S42SendSheetState extends State<S42SendSheet> {
  static const int _max = 10, _noteMax = 140;
  static const Duration _debounce = Duration(milliseconds: 250);

  final TextEditingController _search = TextEditingController();
  final TextEditingController _note = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final FocusNode _noteFocus = FocusNode();
  final List<SendPerson> _picked = [];

  Timer? _wait;
  int _ask = 0;

  /// The query [_matches] answers; null until the first answer for what's typed.
  String? _answered;
  List<SendPerson> _matches = const [];
  bool _failed = false;

  _File? _remote;

  bool _sending = false;

  /// Why the last Send didn't go (shown in the sheet, which stays open).
  String? _problem;

  @override
  void initState() {
    super.initState();
    if (_local == null && widget.resourceId != null) _fetchResource();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    _note.dispose();
    _searchFocus.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  String get _typed => HandleLookup.bare(_search.text);

  // ---------- the file ----------

  _File? get _local {
    for (final d in widget.session.documents) {
      if (d.id == widget.docId) return (title: d.title, pages: d.pages, mb: d.mb, public: false);
    }
    for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources]) {
      if (r.id == widget.resourceId) return (title: r.title, pages: r.pages, mb: r.mb, public: true);
    }
    return null;
  }

  /// A resource opened from Explore isn't in the session: read its title, pages and size (read-only, like S32).
  Future<void> _fetchResource() async {
    try {
      final m = await SupabaseConfig.client.from('resources').select('title, page_count, size_bytes').eq('id', widget.resourceId!).maybeSingle();
      if (m == null || !mounted) return;
      final bytes = (m['size_bytes'] as num?)?.toInt() ?? 0;
      setState(() => _remote = (
            title: (m['title'] ?? 'Study material').toString(),
            pages: (m['page_count'] as num?)?.toInt() ?? 1,
            mb: double.parse((bytes / (1024 * 1024)).toStringAsFixed(1)),
            public: true,
          ));
    } catch (_) {
      // offline: the row stays out; the sheet still works
    }
  }

  // ---------- search ----------

  void _changed(String _) {
    _wait?.cancel();
    _ask++;
    final q = _typed;
    setState(() {
      _answered = null;
      _matches = const [];
      _failed = false;
    });
    if (q.isNotEmpty) _wait = Timer(_debounce, () => _lookup(q));
  }

  Future<void> _lookup(String q) async {
    final ask = ++_ask;
    try {
      final found = await HandleLookup.search(q, me: widget.session.userProfile.handle);
      if (!mounted || ask != _ask) return;
      setState(() {
        _answered = q;
        _matches = found;
      });
    } catch (_) {
      if (!mounted || ask != _ask) return;
      setState(() {
        _answered = q;
        _failed = true;
      });
    }
  }

  bool _isPicked(SendPerson p) => _picked.contains(p);

  void _toggle(SendPerson p) {
    HapticFeedback.selectionClick();
    _wait?.cancel();
    _ask++;
    setState(() {
      _problem = null;
      if (_isPicked(p)) {
        _picked.remove(p);
      } else if (_picked.length < _max) {
        _picked.add(p);
      }
      // wire.js: a pick clears the field and keeps it focused for the next name
      _search.clear();
      _answered = null;
      _matches = const [];
      _failed = false;
    });
  }

  void _remove(SendPerson p) {
    HapticFeedback.selectionClick();
    setState(() {
      _picked.remove(p);
      _problem = null;
    });
  }

  /// Return on the keyboard picks the top match, once there's an answer for what's typed.
  void _submitted(String _) {
    if (_answered == _typed && _matches.isNotEmpty && !_isPicked(_matches.first) && _picked.length < _max) _toggle(_matches.first);
  }

  static String _who(List<String> handles) => handles.isEmpty
      ? ''
      : handles.length == 1
          ? handles.first
          : '${handles.first} and ${handles.length - 1} ${handles.length == 2 ? 'other' : 'others'}';

  static String _notAccepting(List<String> handles) =>
      handles.length == 1 ? '${handles.first} isn’t accepting files' : '${_who(handles)} aren’t accepting files';

  Future<void> _send() async {
    if (_sending || _picked.isEmpty) return;
    HapticFeedback.lightImpact();
    PlixDocument? doc;
    for (final d in widget.session.documents) {
      if (d.id == widget.docId) doc = d;
    }
    String? pdfPath;
    if (doc != null) {
      pdfPath = doc.pageImages.isNotEmpty ? doc.pageImages.first : await DocumentFiles.docPdfPath(doc.id);
      if (!mounted) return;
      if (!File(pdfPath).existsSync()) {
        setState(() => _problem = 'This document’s file is missing on this phone.');
        return;
      }
    } else if (widget.resourceId == null) {
      return;
    }
    setState(() {
      _sending = true;
      _problem = null;
    });
    const service = SendService();
    final r = await service.send(
      handles: [for (final p in _picked) p.handle],
      note: _note.text,
      pdfPath: pdfPath,
      title: doc?.title,
      pageCount: doc?.pages,
      resourceId: doc == null ? widget.resourceId : null,
    );
    if (!mounted) return;
    if (r.outcome != SendOutcome.sent) {
      setState(() {
        _sending = false;
        _problem = switch (r.outcome) {
          SendOutcome.nobodyReached => r.notAccepting.isNotEmpty ? _notAccepting(r.notAccepting) : 'No one with that handle',
          SendOutcome.dailyLimit => 'You’ve reached today’s sending limit. Try again tomorrow.',
          SendOutcome.offline => 'Sending needs a connection.',
          SendOutcome.signInRequired => 'Sign in to send. People see your Tag, not your name.',
          SendOutcome.tagRequired => 'Make your Tag first. People send to a Tag.',
          SendOutcome.paused => 'Sending is paused on your account for now.',
          SendOutcome.unavailable => 'This resource isn’t available any more.',
          SendOutcome.tooLarge => 'This file is over 50 MB, so it can’t be sent.',
          _ => 'That didn’t send. Nothing went out, so try again.',
        };
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    ActivityLog.add(
      ActivityKind.sent,
      'Sent ${(_local ?? _remote)?.title ?? 'a file'} to ${_who(r.sent)}',
      target: doc?.id ?? widget.resourceId,
      route: doc != null ? '/library/doc/${doc.id}' : '/explore/r/${widget.resourceId}',
    );
    context.pop();
    final refused = r.notAccepting.isEmpty ? '' : '. ${_notAccepting(r.notAccepting)}';
    final batch = r.batchId;
    showPlixSnackOn(
      messenger,
      'Sent to ${_who(r.sent)}$refused',
      action: batch == null ? null : 'Unsend',
      onAction: batch == null
          ? null
          : () async {
              final saved = await service.unsend(batch);
              showPlixSnackOn(
                messenger,
                saved == null
                    ? 'Couldn’t unsend. Check your connection and try again.'
                    : saved.isEmpty
                        ? 'Unsent. ${r.sent.length == 1 ? r.sent.first : 'They'} won’t see it.'
                        : '${_who(saved)} already saved this, so it can’t be unsent.',
              );
            },
    );
  }

  // ---------- build ----------

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final f = _local ?? _remote;
    final typed = _typed;
    final full = _picked.length >= _max;
    return PlixSheetFrame(
      title: 'Send to a handle',
      foot: [
        PlixSheetButton(label: _sending ? 'Sending…' : 'Send', icon: PlixIcons.send, onTap: _picked.isEmpty || _sending ? null : _send),
      ],
      children: [
        if (f != null)
          SendFileRow(
            thumb: f.public
                ? ResourcePageImage(resourceId: widget.resourceId!, page: 0, sizeBytes: (f.mb * 1024 * 1024).round())
                : DocumentPageImage(docId: widget.docId, page: 0),
            title: f.title,
            meta: '${f.mb} MB · ${PlixFormat.countNoun(f.pages, 'page', 'pages')}',
            public: f.public,
          ),
        SendHandleField(
          controller: _search,
          focusNode: _searchFocus,
          autofocus: true, // wire.js focuses the field as the sheet opens
          onChanged: _changed,
          onSubmitted: _submitted,
        ),
        if (_picked.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s5),
            child: SendRecipientChips(picked: _picked, onRemove: _remove),
          ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s4),
            child: Semantics(
              liveRegion: true,
              child: Text(_problem!, style: PlixType.bodySmall.copyWith(color: px.ink)),
            ),
          ),
        if (full)
          Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s4),
            child: Text('That’s the most for one send: 10 people.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
          ),
        if (typed.isNotEmpty) ..._results(typed) else _noteField(context),
      ],
    );
  }

  List<Widget> _results(String typed) {
    if (_answered != typed) return const []; // asking: nothing flashes
    if (_failed) return const [SendMessage(art: 's42-offline', text: 'Sending needs a connection.')];
    if (_matches.isEmpty) return const [SendMessage(art: 's42-no-match', text: 'No one with that handle')];
    final full = _picked.length >= _max;
    return [
      const SizedBox(height: PlixSpace.s4),
      Semantics(
        container: true,
        label: 'Matching handles',
        child: Column(
          children: [
            for (final p in _matches)
              SendMatchRow(person: p, picked: _isPicked(p), onTap: full && !_isPicked(p) ? null : () => _toggle(p)),
          ],
        ),
      ),
    ];
  }

  // `.px-field`: the label sits above the box (label-medium, Orchid while typing), the placeholder says the limit,
  // the count trails under it (S42 a-pile `sd-note`)
  Widget _noteField(BuildContext context) {
    final px = PlixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: PlixSpace.s5),
      child: ListenableBuilder(
        listenable: _noteFocus,
        builder: (context, field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Note', style: PlixType.labelMedium.copyWith(color: _noteFocus.hasFocus ? Theme.of(context).colorScheme.primary : px.inkMuted)),
            const SizedBox(height: PlixSpace.s2),
            field!,
          ],
        ),
        child: TextField(
          controller: _note,
          focusNode: _noteFocus,
          maxLength: _noteMax,
          minLines: 1,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Add a note · 140 characters',
            floatingLabelBehavior: FloatingLabelBehavior.never,
            counterText: '${PlixFormat.count(_note.text.characters.length)} / $_noteMax',
            counterStyle: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
          ),
        ),
      ),
    );
  }
}
