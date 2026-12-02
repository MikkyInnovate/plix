import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/send_service.dart';
import '../../core/services/activity_log.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_snack.dart';

/// The Library document a received private copy becomes once saved (FR-SND-05).
String sharedDocId(PlixSharedItem item) => 'sent_${item.id}';

/// Opens an item from Shared with me. S10's Shared filter should call this from its shelf's `onOpen`
/// (today it pushes `/library/doc/<send id>`, which isn't a document).
///   request            → S17 (nothing opens until it's accepted)
///   public resource    → S33 viewer (a reference: "No longer available" if it was made private or removed)
///   private copy       → its Library document if already saved, otherwise Save to my Library first, then S12
Future<void> openSharedItem(BuildContext context, AppSession session, PlixSharedItem item) async {
  if (item.isRequest) {
    context.push(R.s17);
    return;
  }
  if (item.kind == 'resource_ref' && item.resourceId != null) {
    context.push('/viewer/resource/${item.resourceId}');
    return;
  }
  final docId = sharedDocId(item);
  if (session.documents.any((d) => d.id == docId)) {
    context.push('/library/doc/$docId');
    return;
  }
  await saveSharedItem(context, session, item, open: true);
}

/// S16 [Save to my Library] (FR-SND-05): downloads the copy through a 10-minute signed link (get_send_url, recipient
/// only), makes it a Library document, and tells the server it's saved, which ends the sender's Unsend window
/// (FR-SND-08). Returns true when it's in the Library.
Future<bool> saveSharedItem(BuildContext context, AppSession session, PlixSharedItem item, {bool open = false}) async {
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final docId = sharedDocId(item);
  if (session.documents.any((d) => d.id == docId)) {
    if (open) router.push('/library/doc/$docId');
    return true;
  }
  showPlixSnackOn(messenger, 'Saving to your Library…');
  final path = await const SendService().saveToLibrary(item.id, docId);
  if (path == null) {
    showPlixSnackOn(messenger, 'That didn’t save. It may not be available any more, or you’re offline.');
    return false;
  }
  final now = DateTime.now();
  session.addDocument(PlixDocument(
    id: docId,
    title: item.title,
    pages: item.pages,
    mb: item.mb,
    updatedAt: now,
    pageImages: [path],
    sessions: [ClassSession(date: now, pageCount: item.pages)],
  ));
  ActivityLog.add(ActivityKind.received, 'Saved ${item.title} from ${item.sender.handle}', target: docId, route: '/library/doc/$docId');
  await session.refreshShared();
  showPlixSnackOn(messenger, 'Saved to your Library');
  if (open) router.push('/library/doc/$docId');
  return true;
}

/// S16 · Library: Shared with me. Reads `sends` addressed to me (RLS: recipient only) through
/// [AppSession.sharedItems]; requests wait in S17.
class S16SharedScreen extends StatefulWidget {
  const S16SharedScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S16SharedScreen> createState() => _S16SharedScreenState();
}

class _S16SharedScreenState extends State<S16SharedScreen> {
  @override
  void initState() {
    super.initState();
    widget.session.refreshShared();
  }

  static String _when(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final session = widget.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final requests = session.sharedItems.where((i) => i.isRequest).toList();
        final shared = session.sharedItems.where((i) => !i.isRequest).toList();
        return Scaffold(
          backgroundColor: px.ground,
          appBar: AppBar(
            backgroundColor: px.ground,
            elevation: 0,
            leading: IconButton(
              tooltip: 'Back',
              icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
              onPressed: () => context.pop(),
            ),
            title: Text('Shared with me', style: PlixType.titleLarge.copyWith(color: px.ink)),
          ),
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: session.refreshShared,
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, PlixNavDock.listBottomPad(context, scan: true)),
                children: [
                  if (session.signedIn && requests.isNotEmpty) ...[
                    InkWell(
                      onTap: () => context.push(R.s17),
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: px.primaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(PlixRadius.card),
                          border: Border.all(color: px.primary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            Icon(PhosphorIconsRegular.tray, color: px.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Requests (${PlixFormat.count(requests.length)})',
                                style: PlixType.titleSmall.copyWith(color: px.primary, fontWeight: FontWeight.w700),
                              ),
                            ),
                            Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.primary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (shared.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Text(
                        'Files your friends send you land here.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                      ),
                    ),
                  for (final item in shared)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SharedCard(
                        item: item,
                        when: _when(item.date),
                        inLibrary: session.documents.any((d) => d.id == sharedDocId(item)),
                        onOpen: () => openSharedItem(context, session, item),
                        onSave: () => saveSharedItem(context, session, item),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SharedCard extends StatelessWidget {
  const _SharedCard({required this.item, required this.when, required this.inLibrary, required this.onOpen, required this.onSave});

  final PlixSharedItem item;
  final String when;
  final bool inLibrary;
  final VoidCallback onOpen;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(PlixRadius.card),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: px.cardBg,
          borderRadius: BorderRadius.circular(PlixRadius.card),
          border: Border.all(color: px.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlixTagAvatar(emoji: item.sender.emoji, color: PlixTagColors.byId(item.sender.colorId), handle: item.sender.handle, size: 28),
                const SizedBox(width: 8),
                Text(item.sender.handle, style: PlixType.labelMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(when, style: PlixType.labelSmall.copyWith(color: px.inkMuted)),
              ],
            ),
            const SizedBox(height: 10),
            Text(item.title, style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              '${PlixFormat.countNoun(item.pages, 'page', 'pages')} · ${item.mb} MB',
              style: PlixType.bodySmall.copyWith(color: px.inkMuted),
            ),
            if (item.note != null && item.note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.small)),
                child: Text('“${item.note!}”', style: PlixType.bodySmall.copyWith(color: px.ink, fontStyle: FontStyle.italic)),
              ),
            ],
            if (!inLibrary) ...[
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: onSave,
                icon: Icon(PhosphorIconsRegular.downloadSimple, size: 16),
                label: const Text('Save to my Library'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
