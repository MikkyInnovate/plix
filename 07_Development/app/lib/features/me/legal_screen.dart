import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../ui/press_scale.dart';

/// Off until the words are reviewed: the copy is a draft with sample company details and nobody should read it as Plix's
/// terms. While it's off Settings doesn't open these pages.
const bool plixLegalLive = true; // Mikky, 2026-11-30: on for testing; text still the unreviewed draft

/// S64 Privacy and S65 Terms: one calm reading column. What stands in square brackets is a placeholder in the draft.
class LegalScreen extends StatelessWidget {
  const LegalScreen.privacy({super.key})
      : title = 'Privacy',
        summary = _privacySummary,
        sections = _privacy;

  const LegalScreen.terms({super.key})
      : title = 'Terms',
        summary = _termsSummary,
        sections = _terms;

  final String title, summary;
  final List<(String, List<String>)> sections;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final body = PlixType.bodyMedium.copyWith(color: px.inkMuted);
    final head = PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700);
    Widget h(String t) => Semantics(header: true, child: Text(t, style: head));
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        centerTitle: true,
        leading: Center(
          child: PressScale(
            onTap: () => context.pop(),
            semanticLabel: 'Back to Settings',
            child: Container(
              width: PlixSpace.s10,
              height: PlixSpace.s10,
              decoration: BoxDecoration(color: px.surfaceContainerLow, shape: BoxShape.circle),
              child: Icon(PlixIcons.back, size: PlixIcon.md, color: px.ink),
            ),
          ),
        ),
        title: Text(title, style: PlixType.titleMedium.copyWith(color: px.ink)),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixNavDock.listBottomPad(context)),
        children: [
          Text('Draft with sample details. Not reviewed by a lawyer yet.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
          const SizedBox(height: PlixSpace.s5),
          Container(
            padding: const EdgeInsets.all(PlixSpace.s6),
            decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [h('In short'), const SizedBox(height: PlixSpace.s3), Text(summary, style: body)],
            ),
          ),
          for (final (t, ps) in sections) ...[
            const SizedBox(height: PlixSpace.s9),
            h(t),
            for (final p in ps) Padding(padding: const EdgeInsets.only(top: PlixSpace.s3), child: Text(p, style: body)),
          ],
        ],
      ),
    );
  }
}

const String _privacySummary =
    'You can explore and download on Plix without an account. Your scans and private notes stay on your phone unless you sign in and back them up. Other students see only your Tag, never your real name.';

const List<(String, List<String>)> _privacy = [
  (
    '1. Without an account',
    [
      'You don’t need an account to explore or download.',
      'Scans and private notes stay on your device. Plix doesn’t keep a copy unless you sign in and back them up.',
    ],
  ),
  (
    '2. When you sign in',
    [
      'You sign in only to publish, back up, report or send. You can use Google, Apple, or an email and password.',
      'Backup is optional and has a Wi-Fi only setting in Settings. Notes you made before signing in are kept and offered for backup.',
    ],
  ),
  (
    '3. What other students see',
    [
      'The Tag is your whole public identity: a handle, an emoji and a colour. Plix shows no real name and no profile photo.',
      'Real names and emails are never shown publicly. Everything you publish is tied to your Tag.',
    ],
  ),
  (
    '4. University and level',
    [
      'If you choose a university and level, Plix uses them to rank search results. They are never used to limit what you can see.',
      'Both are optional. A university you add that isn’t listed is kept so the team can review it.',
    ],
  ),
  (
    '5. Sending files',
    [
      'You choose who can send you files: anyone, only people you’ve accepted, or no one. First-time senders go to Requests, and you can block or report a sender.',
    ],
  ),
  (
    '6. Notifications',
    [
      'Plix only notifies you about things that concern you, such as a file sent to you or a change to something you published. Plix never sends reminders. Each type has a switch in Settings.',
    ],
  ),
  (
    '7. Reporting and takedowns',
    [
      'If a resource uses your work without permission, rights holders can send a takedown request from the web form. A valid request hides the resource within 48 hours while it is checked.',
    ],
  ),
  (
    '8. Deleting your account',
    [
      'You can delete your account in the app: Me, Settings, Delete account. It removes your Tag and your private documents, and private files are cleared within 24 hours.',
      'You choose what happens to your public resources: remove them, or keep them as “Deleted user”.',
      'If you can’t open the app, the web page for account deletion does the same.',
    ],
  ),
  (
    '9. Who runs Plix',
    [
      'Plix is run by [Plix Demo Ltd], [1 Demo Road, Lagos]. Privacy questions: [hello@plix.example].',
    ],
  ),
  (
    '10. Changes to this page',
    [
      'If this page changes, the new version will show here with its date: [9 November 2026].',
    ],
  ),
];

const String _termsSummary =
    'Plix is free. Share only what is yours to share, and be kind to other students. If something breaks the rules, the team can hide or remove it.';

const List<(String, List<String>)> _terms = [
  (
    '1. Using Plix',
    [
      'Plix is a free app for scanning, organising and sharing study material. You can explore and download without an account.',
      'You need to sign in to publish, back up, report or send.',
    ],
  ),
  (
    '2. Your Tag',
    [
      'Your Tag is how others know you. It is the only identity shown in the app. There is no real name and no profile photo.',
    ],
  ),
  (
    '3. What you can share',
    [
      'The public library takes past questions and student-made notes. Textbooks can be shared only if they have a free licence or you wrote them.',
      'The rule is simple: if it’s sold, it can’t be shared here. That includes lecturer handouts that are sold.',
      'Share only what you have the right to share.',
    ],
  ),
  (
    '4. Reviews and removals',
    [
      'Some publications are reviewed before they go live. Textbooks are always reviewed.',
      'A resource that is reported or breaks these rules can be hidden or removed. If it is removed, the point it earned is taken back.',
    ],
  ),
  (
    '5. Takedown requests',
    [
      'Rights holders can ask for a resource to be taken down using the takedown form on the web. A valid request hides the resource within 48 hours. If it is upheld, the resource is removed. If it is dismissed, the resource comes back with its point.',
    ],
  ),
  (
    '6. Points and rewards',
    [
      'A resource earns a point after it is live, passes review, and has been opened by 5 or more different people. Any rewards are run by the team outside the app, with published rules and a manual check of every winner.',
    ],
  ),
  (
    '7. Sending files',
    [
      'You choose who can send you files. If someone sends you something you don’t want, you can decline, block or report them.',
    ],
  ),
  (
    '8. Your account',
    [
      'You can delete your account at any time in Settings. Private files are cleared within 24 hours. Your choice for public resources is remove them, or keep them as “Deleted user”.',
    ],
  ),
  (
    '9. Who runs Plix',
    [
      'Plix is run by [Plix Demo Ltd], [1 Demo Road, Lagos]. Questions: [hello@plix.example]. These terms are governed by [the laws of Nigeria, in the courts of Lagos].',
    ],
  ),
  (
    '10. Changes to these terms',
    [
      'If these terms change, the new version will show here with its date: [9 November 2026].',
    ],
  ),
];
