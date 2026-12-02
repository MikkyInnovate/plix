import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../annotate/annotate.dart';
import '../../../core/services/share_stamp.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/routes.dart';
import '../../../router/sheet_page.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/share_origin.dart';
import '../../library/widgets/document_page_image.dart';
import '../earned_icon_peel.dart';
import 'moment_a_sheet.dart';
import 'moment_b_shelf.dart';
import 'moment_c_toast.dart';

/// The three publish moments on trial (Mikky, 2026-12-01: the banner and the S41 sheet "repeat each other", try three).
/// A is the default; test builds (`annotateOn`) cycle it with a long-press on the success surface, and the choice is
/// kept. Release builds never change it.
enum PublishMomentLook {
  /// The S40 sheet becomes the success state in place: its cover flies to the card, Publish becomes the Live chip.
  a('A', 'One sheet'),

  /// Full screen: the document stamps onto a shelf, the Tag peels on beside it, then it all goes back to Library.
  b('B', 'Shelf stamp'),

  /// No sheet: back on the document, the Live chip arrives, a tier 2 toast says it, the header offers sharing.
  c('C', 'Toast on the document');

  const PublishMomentLook(this.letter, this.label);
  final String letter;
  final String label;

  PublishMomentLook get next => PublishMomentLook.values[(index + 1) % PublishMomentLook.values.length];
}

/// The look in use. Only the test-build picker changes it.
final ValueNotifier<PublishMomentLook> publishMomentLook = ValueNotifier(PublishMomentLook.a);

const String _prefKey = 'publish_moment_look';
bool _restored = false;

/// Test builds: puts back the look picked last time. Cheap to call more than once.
void restorePublishMomentLook() {
  if (!annotateOn || _restored) return;
  _restored = true;
  SharedPreferences.getInstance().then((p) {
    final name = p.getString(_prefKey);
    for (final l in PublishMomentLook.values) {
      if (l.name == name) publishMomentLook.value = l;
    }
  }).ignore();
}

/// Test builds only: moves to the next look, says so and keeps it. Returns false (and does nothing) otherwise.
bool cyclePublishMomentLook(BuildContext context) {
  if (!annotateOn) return false;
  final next = publishMomentLook.value.next;
  publishMomentLook.value = next;
  HapticFeedback.selectionClick();
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger != null) showPlixSnackOn(messenger, 'Publish moment ${next.letter} · ${next.label}');
  SharedPreferences.getInstance().then((p) => p.setString(_prefKey, next.name)).ignore();
  return true;
}

/// Share links (useplix.app/r/…) are off until the page is live. Until then, sharing hands over the stamped PDF.
const bool shareLinkLive = bool.fromEnvironment('SHARE_LINK_LIVE');

/// What the share action really does, in its own words.
String get publishShareLabel => shareLinkLive ? 'Share link' : 'Share file';

/// The one line VoiceOver and TalkBack hear, once per publish.
String publishAnnouncement({required bool live}) => live ? 'Published. Your notes are live.' : 'Sent for review. We’ll tell you when it’s live.';

/// Look C's S12 hooks follow this: the document that has just gone live in look C, so its Live chip arrives and its
/// header offers sharing. Set before the session hears about the publish, so the chip never pops in first.
final ValueNotifier<String?> publishJustLanded = ValueNotifier(null);

/// Everything a moment needs to know about one publish.
class PublishLanding {
  const PublishLanding({required this.docId, required this.live, required this.first, this.thumbFrom, this.buttonFrom});

  final String docId;

  /// Live now (tier 2), rather than sent for review (no celebration).
  final bool live;

  /// This student's first live resource: the Peek icon is earned, and it takes the celebration (celebration.md).
  final bool first;

  /// Look A: where S40's cover and Publish button were, in the sheet's own coordinates.
  final Rect? thumbFrom, buttonFrom;
}

PlixDocument? publishedDoc(AppSession s, String docId) {
  for (final d in s.documents) {
    if (d.id == docId) return d;
  }
  return null;
}

/// After [AppSession.publishDocument]: is this the first resource of theirs to go live (and Peek not shown yet)?
bool isFirstLivePublish(AppSession s, String docId) =>
    publishedDoc(s, docId)?.status == 'live' && !s.peekMomentSeen && s.documents.where((d) => d.status == 'live').length == 1;

/// "Your MTH 101 notes are live" from the real answers on S40; the first publish uses the tier 2 line itself.
String publishHeadline(AppSession s, String docId, {required bool live, required bool first}) {
  if (!live) return 'Sent for review';
  if (first) return 'It’s live. Share it.';
  final rec = s.publishRecord(docId);
  final type = rec?.type;
  final noun = switch (type) {
    'Past questions' => 'past questions',
    'Textbook' => 'textbook',
    'Study materials' => 'study materials',
    _ => 'notes',
  };
  final code = (rec?.courseCode ?? publishedDoc(s, docId)?.courseCode ?? '').trim();
  final course = code.isEmpty || code == 'NOTE' ? '' : '$code ';
  return 'Your $course$noun ${type == 'Textbook' ? 'is' : 'are'} live';
}

void announcePublished(BuildContext context, {required bool live}) {
  SemanticsService.sendAnnouncement(View.of(context), publishAnnouncement(live: live), Directionality.of(context));
}

/// Opens S42 for this document (they're signed in: they just published).
void sendPublished(GoRouter router, String docId) => router.push('${R.s42}?doc=$docId');

/// The share action, honest about what it shares: the link once share links are live, otherwise the PDF with its
/// "Shared on Plix" stamp, and Send to a handle when there's no PDF on the phone.
Future<void> sharePublished(BuildContext context, AppSession s, String docId, {required GoRouter router}) async {
  final doc = publishedDoc(s, docId);
  if (doc == null) return;
  final origin = shareOrigin(context);
  final resourceId = s.publishRecord(docId)?.resourceId;
  try {
    if (shareLinkLive && resourceId != null && resourceId.isNotEmpty) {
      await Share.share('https://${ShareStamp.link(resourceId: resourceId, live: true)}', subject: doc.title, sharePositionOrigin: origin);
      return;
    }
    final path = doc.pageImages.isEmpty ? null : doc.pageImages.first;
    if (path == null || !path.toLowerCase().endsWith('.pdf') || !File(path).existsSync()) {
      sendPublished(router, docId);
      return;
    }
    final stamped = await ShareStamp.stampedCopy(
      pdfPath: path,
      handle: s.userProfile.handle,
      link: ShareStamp.link(resourceId: resourceId, live: shareLinkLive),
    );
    await Share.shareXFiles([XFile(stamped, mimeType: 'application/pdf')], subject: doc.title, sharePositionOrigin: origin);
  } catch (_) {
    if (context.mounted) showPlixSnack(context, 'We couldn’t open that file. Try again.');
  }
}

/// The earned-icon moment (Peek, the first live resource): it replaces the tier 2 beat (celebration.md).
void showPeekMoment(OverlayState overlay, AppSession s, {VoidCallback? onLeaving}) {
  s.setPeekMomentSeen();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => EarnedIconPeel(
      name: 'Peek',
      reason: 'Your first resource is live',
      asset: peekIconAsset,
      onLeaving: onLeaving ?? () {},
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

const String peekIconAsset = 'assets/images/app_icons/v3-tag/svg/01-peek-composite.svg';

/// Look C sets [publishJustLanded] before the session changes; the others leave it alone.
void primePublishMoment(String docId) {
  if (publishMomentLook.value == PublishMomentLook.c) publishJustLanded.value = docId;
}

/// Runs look B or C after S40 has closed (look A stays inside S40). [nav] is the root navigator.
Future<void> landPublishMoment({
  required NavigatorState nav,
  required GoRouter router,
  required AppSession session,
  required PublishLanding landing,
  bool replay = false,
}) async {
  final look = publishMomentLook.value;
  // the S40 sheet is on its way out
  await Future<void>.delayed(PlixMotion.sheetExit.duration);
  if (!nav.mounted) return;
  final ctx = nav.context;
  if (!ctx.mounted) return;
  switch (look) {
    case PublishMomentLook.a:
      // Only a replay gets here: S40 carries A itself.
      showModalBottomSheet<void>(
        context: ctx,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        barrierColor: plixSheetScrim(ctx),
        sheetAnimationStyle: plixSheetMotion(ctx),
        builder: (_) => PublishMomentSheet(session: session, landing: landing, router: router),
      );
    case PublishMomentLook.b:
      nav.push(PublishMomentShelf.route(session: session, landing: landing, router: router));
    case PublishMomentLook.c:
      if (replay) {
        replayLiveChip(landing.docId);
        publishJustLanded.value = null; // so the chip hears it again
      }
      publishJustLanded.value = landing.docId;
      showPublishToast(nav: nav, router: router, session: session, landing: landing);
  }
}

/// Test builds: long-press on any success surface moves to the next look and plays it for the same publish. Nothing is
/// written anywhere: the document is already live.
void replayPublishMoment(BuildContext context, {required AppSession session, required PublishLanding landing, required VoidCallback close}) {
  final nav = Navigator.of(context, rootNavigator: true);
  final router = GoRouter.of(context);
  if (!cyclePublishMomentLook(context)) return;
  close();
  unawaited(landPublishMoment(
    nav: nav,
    router: router,
    session: session,
    replay: true,
    landing: PublishLanding(docId: landing.docId, live: landing.live, first: false),
  ));
}

/// A page of the document as a card cover: white paper, a hairline, small corners.
class PublishCover extends StatelessWidget {
  const PublishCover({super.key, required this.docId, this.radius = PlixRadius.thumbnail, this.sticker = 0});

  final String docId;
  final double radius;

  /// 0 to 1: how far the page has become a sticker (the white die-cut edge and the flat sticker shadow).
  final double sticker;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border:
            sticker > 0 ? Border.all(color: px.stickerCut, width: PlixC.tagStickerCutWidth * 1.5 * sticker, strokeAlign: BorderSide.strokeAlignOutside) : null,
        boxShadow: sticker > 0
            ? [
                for (final s in px.stickerElevation) BoxShadow(color: s.color, offset: s.offset * sticker, blurRadius: s.blurRadius),
                // a hairline round the white cut, so the sticker holds its edge on a white ground
                BoxShadow(color: px.line.withValues(alpha: sticker), spreadRadius: PlixC.tagStickerCutWidth * 1.5 * sticker + PlixC.inputBorderWidth),
              ]
            : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: px.lineStrong.withValues(alpha: 1 - sticker), width: PlixC.inputBorderWidth, strokeAlign: BorderSide.strokeAlignOutside),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: DocumentPageImage(docId: docId, page: 0)),
    );
  }
}

/// A value of [c] mapped through [i] and [curve], for timelines on one controller.
double phase(double t, double begin, double end, [Curve curve = Curves.linear]) {
  if (t <= begin) return 0;
  if (t >= end) return 1;
  return curve.transform((t - begin) / (end - begin));
}

@visibleForTesting
void resetPublishMomentForTest() {
  publishMomentLook.value = PublishMomentLook.a;
  publishJustLanded.value = null;
  _restored = false;
}
