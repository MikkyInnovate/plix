import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/copied_link.dart';
import '../../../core/services/drive_link.dart';
import '../../../ui/plix_snack.dart';
import '../../capture/drive_import_screen.dart';
import '../../video/focus_player_screen.dart';
import '../../video/youtube_link.dart';

/// S30 smart paste (Mikky, 2026-12-01): under the search field, "Watch the video you copied" when a link is probably on
/// the clipboard. Asks when Explore appears (first build, back on the tab) and when the app comes back to the front.
/// Nothing is read until Watch: then iOS may ask once to allow the paste. A Google Drive link goes to "From Google
/// Drive" instead (2026-12-01); neither: a quiet snackbar.
/// Dismissed or used: hidden until something new is copied (the pasteboard's change count).
class CopiedVideoCard extends StatefulWidget {
  const CopiedVideoCard({super.key});

  @override
  State<CopiedVideoCard> createState() => _CopiedVideoCardState();
}

class _CopiedVideoCardState extends State<CopiedVideoCard> {
  late final AppLifecycleListener _life;

  /// The pasteboard change count of the copy on offer; null = no card.
  int? _offer;
  bool _visible = false;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _check);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // TickerMode turns on when the Explore tab is shown again (the shell's other tabs keep theirs off).
    final visible = TickerMode.of(context);
    if (visible && !_visible) _check();
    _visible = visible;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final ask = ++_asked;
    final offer = await CopiedLink.pending();
    if (!mounted || ask != _asked || offer == _offer) return;
    setState(() => _offer = offer);
  }

  void _close(int count) {
    CopiedLink.done(count);
    setState(() => _offer = null);
  }

  Future<void> _watch() async {
    final count = _offer;
    if (count == null) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    _close(count);
    final text = data?.text;
    if (text == null || text.trim().isEmpty) return; // paste not allowed, or the copy is gone: nothing to say
    final link = YoutubeLink.find(text);
    if (link != null) {
      context.push(FocusPlayerScreen.location(link));
      return;
    }
    // A Google Drive link (iOS's detectPatterns only says "a web link", so this is known only now): bring it in.
    final drive = DriveLink.find(text);
    if (drive != null) {
      context.push(DriveImportScreen.location(drive.url));
      return;
    }
    showPlixSnack(context, 'That link isn’t a YouTube video or a Google Drive link.');
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    final offer = _offer;
    return AnimatedSize(
      duration: motion.duration,
      curve: motion.curve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: motion.duration,
        child: offer == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                key: ValueKey(offer),
                padding: const EdgeInsets.only(top: PlixSpace.s4),
                // one slim row (Mikky, 2026-12-01: "too big, make it neat")
                child: Builder(builder: (context) {
                  final px = PlixTheme.of(context);
                  return Container(
                    height: PlixSpace.touchTarget + PlixSpace.s3,
                    padding: const EdgeInsetsDirectional.only(start: PlixSpace.s4, end: PlixSpace.s1),
                    decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: BorderRadius.circular(PlixRadius.control)),
                    child: Row(
                      children: [
                        Icon(PhosphorIconsFill.playCircle, size: PlixSpace.s7, color: px.ink),
                        const SizedBox(width: PlixSpace.s3),
                        Expanded(
                          child: Text('Watch the video you copied', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600)),
                        ),
                        TextButton(
                          onPressed: _watch,
                          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.primary, minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
                          child: Text('Watch', style: PlixType.labelLarge.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        IconButton(
                          tooltip: 'Dismiss',
                          onPressed: () => _close(offer),
                          icon: Icon(PlixIcons.close, size: PlixIcon.sm, color: px.inkMuted),
                        ),
                      ],
                    ),
                  );
                }),
              ),
      ),
    );
  }
}
