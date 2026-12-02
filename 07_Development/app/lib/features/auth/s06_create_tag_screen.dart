import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/push_service.dart';
import '../../core/services/supabase_service.dart';
import '../../core/session.dart';
import '../../ui/plix_form_field.dart';

/// S06 · Create your Tag
class S06CreateTagScreen extends StatefulWidget {
  const S06CreateTagScreen({super.key, required this.session, this.isEdit = false, this.saveProfile = _saveProfile});

  final AppSession session;
  final bool isEdit;

  /// Saves the Tag to the account: true when the account really took it. Swapped in tests.
  final Future<bool> Function({required String handle, required String emoji, required String color}) saveProfile;

  static Future<bool> _saveProfile({required String handle, required String emoji, required String color}) async {
    await SupabaseService.updateProfileTag(handle: handle, emoji: emoji, color: color);
    return SupabaseService.client.auth.currentUser != null;
  }

  @override
  State<S06CreateTagScreen> createState() => _S06CreateTagScreenState();
}

class _S06CreateTagScreenState extends State<S06CreateTagScreen> {
  late TextEditingController _handleController;
  late String _selectedEmoji;
  late PlixTagColor _selectedColor;
  bool _saving = false;
  bool _moment = false;

  static const List<String> _allEmojis = [
    '🍉', '☕', '🌶️', '🥑', '🍩', '🍕', '📚', '✏️', '📐', '🔬', '🧪', '🎧', '💡', '🗂️', '🌙', '🍁', '🌻', '🌵', '🌸', '🌊',
    '🐢', '🦊', '🐙', '🐝', '🐼', '🦁', '⭐', '🍄', '🥭', '🍋', '🐸', '🐳', '⚽', '🎨', '🎸', '🎲', '🚀', '🪐', '🎯', '🧩'
  ];

  @override
  void initState() {
    super.initState();
    _selectedEmoji = widget.session.tagEmoji ?? '🐝';
    final colourName = widget.session.tagColour ?? 'coral';
    _selectedColor = PlixTagColors.byId(colourName);

    final initialHandle = widget.session.tagHandle ?? '@davidsokeye';
    _handleController = TextEditingController(text: initialHandle.replaceFirst('@', ''));
    _handleController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _handleController.dispose();
    super.dispose();
  }

  void _onSave() async {
    final raw = _handleController.text.trim();
    if (raw.isEmpty) return;

    final handle = '@$raw';
    setState(() => _saving = true);

    widget.session.setTag(
      emoji: _selectedEmoji,
      colour: _selectedColor.id,
      handle: handle,
    );

    var saved = false;
    try {
      saved = await widget.saveProfile(
        handle: handle,
        emoji: _selectedEmoji,
        color: _selectedColor.id,
      );
    } catch (e) {
      debugPrint('Tag save DB notice: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }

    if (!mounted) return;
    // "@x is yours" only when the account took it.
    if (saved && !widget.isEdit) return setState(() => _moment = true);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final fade = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    return AnimatedSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      child: _moment
          ? TagMoment(
              emoji: _selectedEmoji,
              handle: '@${_handleController.text.trim()}',
              color: _selectedColor,
              onDone: () {
                // FR-NOT-01: ask notification permission after Tag creation (never at launch).
                unawaited(PushService.requestAndRegister());
                if (mounted && context.canPop()) context.pop();
              },
            )
          : _maker(context),
    );
  }

  Widget _maker(BuildContext context) {
    final px = PlixTheme.of(context);
    final raw = _handleController.text.trim();
    final section = PlixType.titleSmall.copyWith(color: px.inkMuted);
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
        titleSpacing: PlixC.appBarTitleGap,
        title: widget.isEdit ? Text('Edit your Tag', style: PlixType.headlineSmall.copyWith(color: px.ink)) : null,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s8),
                children: [
                  if (!widget.isEdit) ...[
                    Semantics(header: true, child: Text('Create your Tag', style: PlixType.headlineLarge.copyWith(color: px.ink))),
                    const SizedBox(height: PlixSpace.s4),
                    Text(
                      'Your Tag is how people see you: a handle, an emoji and a colour. Never your real name.',
                      style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: PlixSpace.s10),
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: PlixTagSticker(emoji: _selectedEmoji, handle: raw.isEmpty ? '@' : '@$raw', color: _selectedColor),
                        ),
                      ),
                    ),
                  ),
                  // px-field with the "@" prefix: label above the box, as S40's fields (UI_Screens/S06-create-tag).
                  PlixFormTextField(
                    label: 'Handle',
                    controller: _handleController,
                    prefix: '@',
                    autocorrect: false,
                    inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[\s@]'))],
                    helper: 'Your handle. People find you by it.',
                  ),
                  const SizedBox(height: PlixSpace.s8),
                  Text('Colour', style: section),
                  const SizedBox(height: PlixSpace.s5),
                  for (final row in [PlixTagColors.all.take(5), PlixTagColors.all.skip(5)])
                    Padding(
                      padding: const EdgeInsets.only(bottom: PlixSpace.s4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final c in row)
                            _Swatch(color: c, selected: c.id == _selectedColor.id, onTap: () => setState(() => _selectedColor = c)),
                        ],
                      ),
                    ),
                  const SizedBox(height: PlixSpace.s6),
                  Text('Emoji', style: section),
                  const SizedBox(height: PlixSpace.s4),
                  GridView.count(
                    crossAxisCount: 6,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final e in _allEmojis)
                        Semantics(
                          button: true,
                          selected: e == _selectedEmoji,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _selectedEmoji = e),
                            child: Center(
                              child: AnimatedContainer(
                                duration: PlixMotion.stateChange.duration,
                                curve: PlixMotion.stateChange.curve,
                                width: PlixSpace.touchTarget,
                                height: PlixSpace.touchTarget,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  // tag-maker emoji cell: 12 corners, white ground and a 2 dp selected-border when picked
                                  color: e == _selectedEmoji ? px.surface : px.surface.withValues(alpha: 0),
                                  borderRadius: BorderRadius.circular(PlixRadius.field),
                                  border: Border.all(
                                    color: e == _selectedEmoji ? px.selectedBorder : px.selectedBorder.withValues(alpha: 0),
                                    width: 2,
                                  ),
                                ),
                                // the picker shows the glyph the Tag wears (PlixEmoji), so the pick matches the sticker above
                                child: Text(e, style: PlixEmoji.style(PlixType.headlineMedium.fontSize!, vector: true)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                PlixSpace.insetScreen,
                PlixSpace.s5,
                PlixSpace.insetScreen,
                math.max<double>(MediaQuery.viewPaddingOf(context).bottom, PlixSpace.s6),
              ),
              decoration: BoxDecoration(color: px.background, border: Border(top: BorderSide(color: px.line))),
              alignment: AlignmentDirectional.centerEnd,
              child: PlixLift(
                enabled: raw.isNotEmpty && !_saving,
                child: FilledButton(
                  onPressed: raw.isNotEmpty && !_saving ? _onSave : null,
                  style: raw.isNotEmpty && !_saving ? null : FilledButton.styleFrom(side: BorderSide.none),
                  child: _saving
                      ? const SizedBox.square(
                          dimension: PlixC.buttonIconSize,
                          child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth),
                        )
                      : Text(widget.isEdit ? 'Save' : 'Done'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Tag colour: chosen = an ink ring with a surface gap, plus a tick in the Tag's own ink.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final PlixTagColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    const double size = PlixSpace.s10;
    return Semantics(
      button: true,
      selected: selected,
      label: '${color.id[0].toUpperCase()}${color.id.substring(1)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: PlixSpace.touchTarget,
          height: PlixSpace.touchTarget,
          padding: const EdgeInsets.all(PlixSpace.s1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PlixRadius.tag(size) + PlixSpace.s2),
            border: Border.all(color: selected ? px.ink : px.ink.withValues(alpha: 0), width: 2),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: color.bg, borderRadius: BorderRadius.circular(PlixRadius.tag(size))),
            child: selected ? Icon(PlixIcons.tick, size: PlixIcon.md, color: color.on) : null,
          ),
        ),
      ),
    );
  }
}

/// S06 Tag moment: the student's own Tag settles in with its corner peeled. A tap, or 2.2 s, carries on.
class TagMoment extends StatefulWidget {
  const TagMoment({super.key, required this.emoji, required this.handle, required this.color, required this.onDone});

  final String emoji, handle;
  final PlixTagColor color;
  final VoidCallback onDone;

  @override
  State<TagMoment> createState() => _TagMomentState();
}

class _TagMomentState extends State<TagMoment> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _started = false, _done = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: PlixMotion.stickerSettle.duration);
    _timer = Timer(const Duration(milliseconds: 1600) + PlixMotion.stickerSettle.duration, _go);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.disableAnimationsOf(context) ? _c.value = 1 : _c.forward();
    plixHaptic(PlixHaptics.celebrationLand);
  }

  void _go() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    const double scale = PlixC.tagStickerScale * 1.25;
    return Scaffold(
      backgroundColor: px.background,
      body: Semantics(
        liveRegion: true,
        onTap: _go,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _go,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.s8, 0, PlixSpace.s8, PlixSpace.s12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: PlixSpace.s14 * 2.4,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.all(PlixSpace.s8),
                          child: AnimatedBuilder(
                            animation: _c,
                            builder: (context, child) {
                              final v = PlixMotion.stickerSettle.curve.transform(_c.value);
                              return Transform.scale(scale: 1.22 - 0.22 * v, child: child);
                            },
                            child: CustomPaint(
                              foregroundPainter: _PeelCorner(ground: px.background, line: px.lineStrong, back: PlixPalette.grey100, cut: px.stickerCut),
                              child: PlixTagSticker(emoji: widget.emoji, handle: widget.handle, color: widget.color, scale: scale),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: PlixSpace.s6),
                  Text('${widget.handle} is yours.', textAlign: TextAlign.center, style: PlixType.headlineMedium.copyWith(color: px.ink)),
                  const SizedBox(height: PlixSpace.s6),
                  Text(
                    'That’s how people will see you on Plix.',
                    textAlign: TextAlign.center,
                    style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The Tag's top right corner, folded over: the ground shows where it was, the sticker's white back where it lies.
class _PeelCorner extends CustomPainter {
  const _PeelCorner({required this.ground, required this.line, required this.back, required this.cut});

  final Color ground, line, back, cut;

  @override
  void paint(Canvas canvas, Size size) {
    const double peel = PlixSpace.s5 * PlixC.tagStickerScale * 1.25;
    const double out = PlixC.tagStickerCutWidth + PlixSpace.s3;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(PlixTilt.tagRadians)
      ..translate(-size.width / 2, -size.height / 2);
    final w = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(w - peel - out, -out)
        ..lineTo(w + out, -out)
        ..lineTo(w + out, peel + out)
        ..close(),
      Paint()..color = ground,
    );
    final flap = Path()
      ..moveTo(w - peel, 0)
      ..lineTo(w - peel, peel - PlixRadius.small)
      ..quadraticBezierTo(w - peel, peel, w - peel + PlixRadius.small, peel)
      ..lineTo(w, peel)
      ..close();
    canvas
      ..drawPath(
        flap,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [line, back, cut], stops: const [0.5, 0.56, 1])
              .createShader(Rect.fromLTWH(w - peel, 0, peel, peel)),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PeelCorner old) => old.ground != ground || old.back != back;
}
