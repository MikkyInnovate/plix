import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/send_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';

/// S17 · Requests (members only): new senders wait here; nothing opens until it's accepted. One tonal Accept, a text Decline.
/// Live (sends live patch 2026-12-01): the list is `sends` rows addressed to me with status `request` (RLS: recipient
/// only); answers go to `respond_request`. Decline is silent: the sender is never told (AC-SND-04c). Accepting someone
/// accepts the person, so their next sends arrive straight in Shared with me (AC-SND-04). Report a sender waits for
/// the reports table (A02 People), so ⋯ offers Block only.
class S17RequestsScreen extends StatefulWidget {
  const S17RequestsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S17RequestsScreen> createState() => _S17RequestsScreenState();
}

class _S17RequestsScreenState extends State<S17RequestsScreen> {
  /// Answered on this visit, hidden while the server catches up.
  final Set<String> _answered = {};
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    widget.session.refreshShared();
  }

  List<PlixSharedItem> get _waiting => [
        for (final i in widget.session.sharedItems)
          if (i.isRequest && !_answered.contains(i.id)) i,
      ];

  Future<void> _answer(PlixSharedItem r, String action, String message, {String? snackAction, VoidCallback? onAction}) async {
    if (_busy.contains(r.id)) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy.add(r.id);
      _answered.add(r.id);
    });
    final ok = await const SendService().respond(r.id, action);
    if (!mounted) return;
    setState(() => _busy.remove(r.id));
    if (!ok) {
      setState(() => _answered.remove(r.id));
      showPlixSnackOn(messenger, 'That didn’t go through. Check your connection and try again.');
      return;
    }
    await widget.session.refreshShared();
    showPlixSnackOn(messenger, message, action: snackAction, onAction: onAction);
  }

  /// "Just now", "12 min ago", "1 h ago", "Yesterday", then the date (data.js `ago`).
  static String _ago(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final gap = DateTime.now().difference(d);
    if (gap.inMinutes < 1) return 'Just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
    if (gap.inHours < 24) return '${gap.inHours} h ago';
    if (gap.inHours < 48) return 'Yesterday';
    return '${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: widget.session, builder: (context, _) => _build(context));
  }

  Widget _build(BuildContext context) {
    final px = PlixTheme.of(context);
    final list = _waiting;
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Back to Shared with me', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
        titleSpacing: PlixC.appBarTitleGap,
        title: Text('Requests', style: PlixType.headlineSmall.copyWith(color: px.ink)),
      ),
      body: list.isEmpty
          ? const PlixState(
              art: 's17-request',
              headline: 'No requests right now.',
              body: 'When someone new sends you a file, it waits here until you say yes.',
            )
          : ListView(
              padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixNavDock.listBottomPad(context)),
              children: [
                Row(
                  children: [
                    const PlixArt('s17-request', width: PlixSpace.s13, height: PlixSpace.s11),
                    const SizedBox(width: PlixSpace.s5),
                    Expanded(
                      child: Text(
                        'New senders wait here. Nothing opens until you accept.',
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                      ),
                    ),
                  ],
                ),
                for (final r in list) ...[
                  const SizedBox(height: PlixSpace.s6),
                  PlixRequestCard(
                    senderEmoji: r.sender.emoji,
                    senderHandle: r.sender.handle,
                    senderColor: PlixTagColors.byId(r.sender.colorId),
                    title: r.title,
                    // size and pages, then when it came, on its own line (S17 a-pile `px-request__meta` ×2)
                    meta: '${r.mb} MB · ${PlixFormat.countNoun(r.pages, 'page', 'pages')}\n${_ago(r.date)}',
                    onAccept: () => _answer(r, 'accept', 'Accepted. It’s in Shared with me.', snackAction: 'View', onAction: () {
                      if (mounted) context.pop();
                    }),
                    onDecline: () => _answer(r, 'decline', 'Declined. They won’t know.'),
                    onBlock: () => _answer(r, 'block', 'Blocked ${r.sender.handle}. They can’t send you files.'),
                  ),
                ],
              ],
            ),
    );
  }
}
