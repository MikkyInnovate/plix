import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../annotate/annotate.dart';
import '../../core/services/app_icon_service.dart';
import '../../core/services/local_notify.dart';
import '../../core/services/push_service.dart';
import '../../core/services/send_service.dart';
import '../../core/session.dart';
import '../../router/routes.dart';
import '../../router/sheet_page.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_feel.dart';
import '../../ui/press_scale.dart';
import '../../ui/spring_to.dart';
import '../onboarding/tutorial/tutorial_gate.dart';
import 'legal_screen.dart';
import 's60_me_screen.dart' show MeSection;

/// S62 · Settings Screen
class S62SettingsScreen extends StatefulWidget {
  const S62SettingsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S62SettingsScreen> createState() => _S62SettingsScreenState();
}

class _S62SettingsScreenState extends State<S62SettingsScreen> {
  String _selectedIconKey = 'plix';
  String _whoCanSend = 'anyone'; // 'anyone' | 'accepted' | 'none'

  // Notifications
  bool _notifFilesSent = true;
  bool _notifSendRequests = true;
  bool _notifPubUpdates = true;
  bool _notifHelped = true;
  bool _notifTop10 = true;
  bool _notifEarnedIcons = true;

  // Backup & Scanning
  bool _wifiOnlySync = true;
  bool _textModeDefault = false;

  final List<Map<String, dynamic>> _iconList = [
    {
      'key': 'plix',
      'name': 'Plix',
      'asset': 'assets/images/logo/app-icon/play-store-icon-512.png',
      'unlocked': true,
      'progress': '',
      'need': 0,
      'total': 'default',
      'desc': 'Default icon',
    },
    {
      'key': 'peek',
      'name': 'Peek',
      'asset': 'assets/images/app_icons/v3-tag/svg/01-peek-composite.svg',
      'unlocked': false,
      'progress': '0 of 1 published',
      'need': 1,
      'total': 'published',
      'desc': 'Earn this icon by publishing 1 resource. Resources count once they go live. Making one private later still counts.',
    },
    {
      'key': 'blep',
      'name': 'Blep',
      'asset': 'assets/images/app_icons/v3-tag/svg/02-blep-composite.svg',
      'unlocked': false,
      'progress': '0 of 5 students',
      'need': 5,
      'total': 'helped',
      'desc': 'Earn this icon by helping 5 students. Students helped counts everyone who opened something you shared. It never goes down.',
    },
    {
      'key': 'wink',
      'name': 'Wink',
      'asset': 'assets/images/app_icons/v1-flat/png/03-wink-512.png',
      'unlocked': false,
      'progress': '0 of 5 files',
      'need': 5,
      'total': 'sent',
      'desc': 'Earn this icon by sending 5 files. Every file you send to a handle counts.',
    },
    {
      'key': 'dogear',
      'name': 'Dog-ear',
      'asset': 'assets/images/app_icons/v3-tag/svg/04-dogear-composite.svg',
      'unlocked': false,
      'progress': '0 of 10 published',
      'need': 10,
      'total': 'published',
      'desc': 'Earn this icon by publishing 10 resources. Resources count once they go live.',
    },
    {
      'key': 'chill',
      'name': 'Chill',
      'asset': 'assets/images/app_icons/v3-tag/svg/05-chill-composite.svg',
      'unlocked': false,
      'progress': '0 of 100 pages',
      'need': 100,
      'total': 'pages',
      'desc': 'Earn this icon by scanning 100 pages. Every page you save from the scanner counts.',
    },
    {
      'key': 'aww',
      'name': 'Aww',
      'asset': 'assets/images/app_icons/v3-tag/svg/06-aww-composite.svg',
      'unlocked': false,
      'progress': '0 of 100 students',
      'need': 100,
      'total': 'helped',
      'desc': 'Earn this icon by helping 100 students. It never goes down.',
    },
  ];

  bool get _guest => !widget.session.signedIn;

  @override
  void initState() {
    super.initState();
    // "Who can send me files" lives on the server (privacy_settings, my row only), so senders are checked against it.
    if (!_guest) {
      const SendService().whoCanSend().then((v) {
        if (mounted) setState(() => _whoCanSend = v);
      }).catchError((_) {});
      PushService.loadSettings().then((prefs) {
        if (prefs == null || !mounted) return;
        setState(() {
          for (final entry in _notifColumns.entries) {
            final v = prefs[entry.value];
            if (v != null) _saved[entry.key] = v;
          }
          _notifFilesSent = prefs['send_received'] ?? _notifFilesSent;
          _notifSendRequests = prefs['send_request'] ?? _notifSendRequests;
          _notifPubUpdates = prefs['status_change'] ?? _notifPubUpdates;
          _notifHelped = prefs['helped'] ?? _notifHelped;
          _notifTop10 = prefs['top10'] ?? _notifTop10;
          _notifEarnedIcons = prefs['icon_earned'] ?? _notifEarnedIcons;
        });
      }).catchError((_) {});
    }
    // The ring follows the icon iOS is really showing (null off iOS: keep the default).
    AppIconService.currentKey().then((key) {
      if (key != null && mounted) setState(() => _selectedIconKey = key);
    });
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        for (final k in p.getKeys().where((k) => k.startsWith('setting.'))) {
          final v = p.getBool(k);
          if (v != null) _saved[k.substring('setting.'.length)] = v;
        }
      });
    });
  }

  /// Switches the home-screen icon (iOS shows its own "You have changed the icon" alert), then moves the ring.
  Future<void> _pickIcon(String key) async {
    if (key == _selectedIconKey) return;
    final error = await AppIconService.set(key);
    if (!mounted) return;
    if (error == null) {
      setState(() => _selectedIconKey = key);
    } else {
      showPlixSnack(context, 'Couldn’t change the icon. Try again.');
    }
  }

  /// Only what the app can count today: publications that are live and students helped. Null for the rest.
  int? _have(Map<String, dynamic> icon) => switch (icon['total']) {
        'published' => widget.session.documents.where((d) => d.status == 'live').length,
        'helped' => widget.session.helpedCount,
        _ => null,
      };

  /// Under a tile: "1 of 5 students" when it's counted, else what earns it ("5 files"). A guest sees how to earn.
  String _meta(Map<String, dynamic> icon) {
    final need = icon['need'] as int;
    if (need == 0) return '';
    if (_guest) return 'How to earn';
    final have = _have(icon);
    final what = (icon['progress'] as String).split(' ').last;
    return have == null ? '$need $what' : '${have > need ? need : have} of $need $what';
  }

  /// Plix is everyone's; the rest are earned by members only (s62.js `earned`).
  bool _earned(Map<String, dynamic> icon) {
    if (icon['unlocked'] as bool) return true;
    if (_guest) return false;
    final have = _have(icon);
    return have != null && have >= (icon['need'] as int);
  }

  /// How to earn an icon (S62-icon v=earn): the slot art, what earns it, real progress when it's counted, and the one
  /// action that earns it. Never a lock, never "unlock".
  void _showEarnSheet(Map<String, dynamic> icon) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = icon['total'] as String;
    final need = icon['need'] as int;
    final have = _guest ? null : _have(icon);
    final desc = icon['desc'] as String;
    final text = _guest
        ? '${desc.split('. ').first}. ${total == 'pages' ? 'Members earn icons. Pages you scan now count once you sign in.' : 'Members earn icons. Sign in to start counting.'}'
        : desc;
    final (IconData? actIcon, String actLabel, String to) = _guest
        ? (null, 'Sign in', '${R.s05}?reason=backup')
        : switch (total) {
            'pages' => (PlixIcons.scan, 'Scan', R.s20),
            'sent' => (PlixIcons.send, 'Send a file', R.s10),
            _ => (PlixIcons.publish, 'Share notes', R.s10),
          };
    showPlixSheet<void>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: PlixArt('s62-icon-slot', width: PlixSpace.s13 * 2, height: PlixSpace.s13 * 2)),
          const SizedBox(height: PlixSpace.s6),
          Semantics(header: true, child: Text('Earn the ${icon['name']} icon', style: PlixType.headlineSmall.copyWith(color: px.ink))),
          const SizedBox(height: PlixSpace.s2),
          Text(text, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
          if (have != null) ...[
            const SizedBox(height: PlixSpace.s6),
            // Settings' progress is near-black, as its switches (`.s62` repoints progress-indicator).
            Theme(
              data: Theme.of(ctx).copyWith(colorScheme: cs.copyWith(primary: cs.inverseSurface)),
              child: PlixEarnProgress(
                current: have > need ? need : have,
                target: need,
                unitOne: switch (total) { 'helped' => 'student', _ => 'published' },
                unitOther: switch (total) { 'helped' => 'students', _ => 'published' },
              ),
            ),
          ],
          const SizedBox(height: PlixSpace.s8),
          PlixQuietButton(
            dark: true,
            expand: true,
            icon: actIcon,
            label: actLabel,
            onTap: () {
              Navigator.pop(ctx);
              _guest || total == 'pages' ? context.push(to) : context.go(to);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _setWhoCanSend(String key) async {
    final before = _whoCanSend;
    if (key == before) return;
    setState(() => _whoCanSend = key);
    try {
      await const SendService().setWhoCanSend(key);
    } catch (_) {
      if (!mounted) return;
      setState(() => _whoCanSend = before);
      showPlixSnack(context, 'That didn’t save. Check your connection and try again.');
    }
  }

  void _showBlocked() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _BlockedPage()));

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final s = widget.session;
    const inset = EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen);
    Widget note(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
          child: Text(t, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        );
    final double used = s.documents.fold<double>(0, (a, d) => a + d.mb);
    final String usedText = used < 1024 ? '${used.toStringAsFixed(1)} MB' : '${(used / 1024).toStringAsFixed(1)} GB';
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        centerTitle: true,
        leading: Center(
          child: PressScale(
            onTap: () => context.pop(),
            semanticLabel: 'Back to Me',
            child: Container(
              width: PlixSpace.s10,
              height: PlixSpace.s10,
              decoration: BoxDecoration(color: px.surfaceContainerLow, shape: BoxShape.circle),
              child: Icon(PlixIcons.back, size: PlixIcon.md, color: px.ink),
            ),
          ),
        ),
        title: Text('Settings', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: PlixNavDock.listBottomPad(context)),
        children: [
          const _Head('App icon'),
          if (_guest)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              child: Text('Icons members earn', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // The current icon's ring reaches past its art: the row starts that much in, so the ring sits on the screen's inset
            // and never runs to the edge.
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen + _IconTile.ring, PlixSpace.s5, PlixSpace.insetScreen + _IconTile.ring, PlixSpace.s3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, icon) in _iconList.indexed) ...[
                  if (i > 0) const SizedBox(width: PlixSpace.s6),
                  _IconTile(
                    name: icon['name'] as String,
                    asset: icon['asset'] as String,
                    meta: _earned(icon) ? '' : _meta(icon),
                    earned: _earned(icon),
                    current: _selectedIconKey == icon['key'],
                    onTap: () => _earned(icon) ? _pickIcon(icon['key'] as String) : _showEarnSheet(icon),
                  ),
                ],
              ],
            ),
          ),
          note(_guest
              ? 'Members earn icons by sharing, scanning and sending. Each one stays yours.'
              : 'Your launcher may take a moment to show the new icon.'),
          const MeSection('Appearance'),
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
            child: ValueListenableBuilder(
              valueListenable: s.themeMode,
              builder: (context, mode, _) => _AppearanceSpringCapsule(
                currentMode: mode.name,
                onModeChanged: (key) => s.setThemeMode(ThemeMode.values.byName(key)),
              ),
            ),
          ),
          if (!_guest) ...[
            const _Head('Who can send me files'),
            _Group([
              for (final (key, label, helper) in const [
                ('anyone', 'Anyone', 'First-time senders go to Requests.'),
                ('accepted', 'Only people I’ve accepted', null),
                ('none', 'No one', null),
              ])
                _Row(
                  label: label,
                  helper: helper,
                  onTap: () => _setWhoCanSend(key),
                  selected: _whoCanSend == key,
                  trailing: Opacity(
                    opacity: _whoCanSend == key ? 1 : 0,
                    child: Container(
                      width: PlixSpace.s8,
                      height: PlixSpace.s8,
                      decoration: BoxDecoration(color: cs.inverseSurface, shape: BoxShape.circle),
                      child: Icon(PlixIcons.tick, size: PlixIcon.sm, color: cs.onInverseSurface),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: PlixSpace.s4),
            _Group([_Row(icon: PhosphorIconsRegular.prohibit, label: 'Blocked handles', onTap: _showBlocked, chev: true)]),
            const _Head('Notifications'),
            _Group([
              _switch(PlixIcons.send, 'Files sent to you', _notifFilesSent, (v) => _notifFilesSent = v),
              _switch(PhosphorIconsRegular.users, 'Send requests', _notifSendRequests, (v) => _notifSendRequests = v),
              _switch(PhosphorIconsRegular.bell, 'Publication updates', _notifPubUpdates, (v) => _notifPubUpdates = v, 'Live, needs a fix or removed'),
              _switch(PhosphorIconsRegular.heart, 'Your notes helped people', _notifHelped, (v) => _notifHelped = v),
              _switch(PlixIcons.navRank, 'Top 10 this month', _notifTop10, (v) => _notifTop10 = v),
              _switch(PhosphorIconsRegular.sticker, 'Earned icons', _notifEarnedIcons, (v) => _notifEarnedIcons = v),
            ]),
            note('Plix never sends reminders.'),
            const _Head('Backup'),
            _Group([_switch(PlixIcons.cloud, 'Back up on Wi-Fi only', _wifiOnlySync, (v) => _wifiOnlySync = v)]),
          ],
          const _Head('Scanning'),
          _Group([
            _switch(PhosphorIconsRegular.textAa, 'Text mode by default', _textModeDefault, (v) => _textModeDefault = v, 'Black and white pages, smaller files'),
          ]),
          const _Head('Storage'),
          _Group([_Row(label: 'Plix uses $usedText on this phone')]),
          const _Head('About'),
          _Group([
            _Row(icon: PhosphorIconsRegular.playCircle, label: 'How Plix works', chev: true, onTap: () => context.push(R.tutorial)),
            _Row(icon: PhosphorIconsRegular.shieldCheck, label: 'Privacy', chev: true, onTap: () => plixLegalLive ? context.push(R.s64) : showPlixSnack(context, 'Privacy isn’t in the app yet.')),
            _Row(icon: PhosphorIconsRegular.fileText, label: 'Terms', chev: true, onTap: () => plixLegalLive ? context.push(R.s65) : showPlixSnack(context, 'Terms aren’t in the app yet.')),
          ]),
          // test builds only (ANNOTATE): see the first run again (Mikky, 2026-11-30)
          if (annotateOn) ...[
            const _Head('Testing'),
            _Group([
              _Row(
                icon: PhosphorIconsRegular.arrowCounterClockwise,
                label: 'Replay onboarding',
                chev: true,
                onTap: () async {
                  await widget.session.replayOnboarding();
                  await TutorialGate.reset(); // the first run includes How Plix works
                  if (context.mounted) context.go(R.s01b);
                },
              ),
              // the sign-up tutorial again (09_Launch/picks/signup-tutorial.html A)
              _Row(
                icon: PhosphorIconsRegular.playCircle,
                label: 'Replay tutorial',
                chev: true,
                onTap: () => context.push(R.tutorial),
              ),
              // the iPhone's own banner (Mikky, 2026-12-01): 5 s later, so there's time to lock the phone or go Home
              _Row(
                icon: PhosphorIconsRegular.bellRinging,
                label: 'Send a test notification',
                helper: 'Arrives in 5 seconds. Lock the phone or go Home to see it',
                onTap: () async {
                  final ok = await LocalNotify.ensurePermission();
                  if (!context.mounted) return;
                  if (!ok) {
                    showPlixSnack(context, 'Notifications are off for Plix. Turn them on in iPhone Settings → Plix.');
                    return;
                  }
                  await LocalNotify.showIn(const Duration(seconds: 5), 'Plix', 'This is how Plix tells you something happened.');
                  if (context.mounted) showPlixSnack(context, 'Test notification in 5 seconds');
                },
              ),
            ]),
          ],
          const _Head('Account'),
          if (_guest)
            _Group([
              _Row(
                icon: PhosphorIconsRegular.signIn,
                label: 'Sign in',
                helper: 'Back up your notes and earn icons',
                chev: true,
                onTap: () => context.push('${R.s05}?reason=backup'),
              ),
            ])
          else
            _Group([
              _Row(
                icon: PhosphorIconsRegular.user,
                label: 'Signed in as',
                below: PlixTagChip(
                  emoji: s.tagEmoji ?? '',
                  handle: s.tagHandle ?? '',
                  color: PlixTagColors.byId(s.tagColour ?? 'butter'),
                ),
              ),
              _Row(
                icon: PhosphorIconsRegular.signOut,
                label: 'Sign out',
                onTap: () {
                  s.signOut();
                  context.pop();
                },
              ),
              _Row(icon: PlixIcons.del, label: 'Delete account', danger: true, chev: true, onTap: () => context.push(R.s63)),
            ]),
          Padding(padding: inset, child: const SizedBox(height: PlixSpace.s8)),
        ],
      ),
    );
  }

  static const Map<String, String> _notifColumns = {
    'Files sent to you': 'send_received',
    'Send requests': 'send_request',
    'Publication updates': 'status_change',
    'Your notes helped people': 'helped',
    'Top 10 this month': 'top10',
    'Earned icons': 'icon_earned',
  };

  /// Switches remember their setting (Mikky, 2026-12-01), saved under "setting.<label>".
  final Map<String, bool> _saved = {};

  void _flip(String label, ValueChanged<bool> set, bool v) {
    setState(() {
      set(v);
      _saved[label] = v;
    });
    SharedPreferences.getInstance().then((p) => p.setBool('setting.$label', v));
    final col = _notifColumns[label];
    if (col != null && !_guest) {
      if (v) PushService.requestAndRegister();
      PushService.updateSetting(col, v);
    }
  }

  Widget _switch(IconData icon, String label, bool value, ValueChanged<bool> set, [String? helper]) {
    final on = _saved[label] ?? value;
    return _Row(
      icon: icon,
      label: label,
      helper: helper,
      onTap: () => _flip(label, set, !on),
      trailing: ExcludeSemantics(child: _InkSwitch(value: on, onChanged: (v) => _flip(label, set, v))),
      toggled: on,
    );
  }
}

/// Settings' switches are near-black when on (n069).
class _InkSwitch extends StatelessWidget {
  const _InkSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    return Theme(
      data: t.copyWith(
        colorScheme: cs.copyWith(primary: cs.inverseSurface, onPrimary: cs.onInverseSurface),
      ),
      child: PlixSwitch(value: value, onChanged: onChanged),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: PlixTheme.of(context).surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.control)),
        child: Column(children: rows),
      );
}

/// A Settings heading (`.s62-h`): bold at title-large size, 32 above, 8 below.
class _Head extends StatelessWidget {
  const _Head(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s9, PlixSpace.insetScreen, PlixSpace.s4),
        child: Semantics(
          header: true,
          child: Text(title, style: PlixType.titleLarge.copyWith(color: PlixTheme.of(context).ink, fontWeight: PlixType.headlineSmall.fontWeight)),
        ),
      );
}

/// S62 · Blocked handles (U/S62-blocked): what blocking does, then the handles. Nothing is stored as blocked yet, so it's
/// the empty state.
class _BlockedPage extends StatefulWidget {
  const _BlockedPage();

  @override
  State<_BlockedPage> createState() => _BlockedPageState();
}

/// Members I blocked (contacts, my rows only). Unblock goes through respond_request.
class _BlockedPageState extends State<_BlockedPage> {
  List<BlockedSender>? _list;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final l = await const SendService().blocked();
      if (mounted) setState(() => _list = l);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _unblock(BlockedSender b) async {
    final ok = await const SendService().unblock(b.id);
    if (!mounted) return;
    if (ok) {
      setState(() => _list = [for (final x in _list ?? const <BlockedSender>[]) if (x.id != b.id) x]);
      showPlixSnack(context, 'Unblocked ${b.profile.handle}');
    } else {
      showPlixSnack(context, 'That didn’t go through. Check your connection and try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final list = _list;
    return Scaffold(
      backgroundColor: px.background,
      appBar: PlixAppBar(title: 'Blocked handles', onBack: () => Navigator.of(context).maybePop()),
      body: ListView(
        padding: EdgeInsets.only(bottom: PlixNavDock.listBottomPad(context)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, 0, PlixSpace.insetScreen, PlixSpace.s5),
            child: Text('They can’t send you files. They aren’t told you blocked them.', style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
          ),
          if (_failed)
            const PlixState(headline: 'This list needs a connection.')
          else if (list == null)
            const SizedBox.shrink()
          else if (list.isEmpty)
            const PlixState(headline: 'Nobody’s blocked.')
          else
            for (final b in list)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s3),
                child: Row(
                  children: [
                    PlixTagAvatar(emoji: b.profile.emoji, color: PlixTagColors.byId(b.profile.colorId), handle: b.profile.handle, size: PlixSpace.s10),
                    const SizedBox(width: PlixSpace.s5),
                    Expanded(child: Text(b.profile.handle, style: PlixType.titleSmall.copyWith(color: px.ink))),
                    TextButton(onPressed: () => _unblock(b), child: const Text('Unblock')),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Row extends StatefulWidget {
  const _Row({
    required this.label,
    this.icon,
    this.helper,
    this.below,
    this.trailing,
    this.onTap,
    this.chev = false,
    this.danger = false,
    this.selected,
    this.toggled,
  });

  final String label;
  final IconData? icon;
  final String? helper;

  /// Under the label (`.s62-r` below): the Tag on Signed in as.
  final Widget? below;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chev;
  final bool danger;
  final bool? selected;
  final bool? toggled;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final w = widget;
    final fg = w.danger ? Theme.of(context).colorScheme.error : px.ink;
    return MergeSemantics(
      child: Semantics(
        button: w.onTap != null && w.toggled == null,
        selected: w.selected,
        toggled: w.toggled,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: w.onTap == null ? null : (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          onTap: w.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: PlixSpace.s12),
            color: _down ? px.surfaceContainer : null,
            padding: EdgeInsets.fromLTRB(w.icon == null ? PlixSpace.s6 : PlixSpace.s5, PlixSpace.s4, PlixSpace.s6, PlixSpace.s4),
            child: Row(
              children: [
                if (w.icon != null) ...[
                  Container(
                    width: PlixSpace.s9,
                    height: PlixSpace.s9,
                    decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.chip)),
                    child: Icon(w.icon, size: PlixIcon.md, color: fg),
                  ),
                  const SizedBox(width: PlixSpace.s5),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(w.label, style: PlixType.bodyLarge.copyWith(color: fg)),
                      if (w.helper != null) ...[
                        const SizedBox(height: PlixSpace.s1),
                        Text(w.helper!, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ],
                      if (w.below != null) ...[const SizedBox(height: PlixSpace.s1), w.below!],
                    ],
                  ),
                ),
                if (w.trailing != null) ...[const SizedBox(width: PlixSpace.s5), w.trailing!],
                if (w.chev) Icon(PlixIcons.chev, size: PlixIcon.md, color: w.danger ? fg : px.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An app icon: the current one wears a near-black ring and a check; one not earned yet is a quiet slot with its progress.
class _IconTile extends StatelessWidget {
  const _IconTile({required this.name, required this.asset, required this.meta, required this.earned, required this.current, required this.onTap});

  final String name;
  final String asset;
  final String meta;
  final bool earned;
  final bool current;
  final VoidCallback onTap;

  /// How far the current icon's ring reaches past the art: a page-colour gap, then the line.
  static const double ring = PlixSpace.s1 + PlixC.appIconTileCurrentBorderWidth;

  static const ColorFilter _grey = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 0.7, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    const double size = PlixSpace.s14;
    final radius = BorderRadius.circular(PlixRadius.control);
    // The 05b composites are vectors (as the design draws them), so they stay sharp at any size. The Plix icon and Wink
    // have only a 512 px PNG here: decoded at the tile's own pixel size, so the phone never shrinks 512 px on the fly.
    final art = earned
        ? ClipRRect(
            borderRadius: radius,
            child: asset.endsWith('.svg')
                // A composite is the full 108-unit adaptive-icon canvas; a launcher shows its inner 72, as the 512 PNGs
                // do. Scaled to that window, so every tile is framed like the Plix one beside it.
                ? Transform.scale(scale: 108 / 72, child: SvgPicture.asset(asset, width: size, height: size, fit: BoxFit.cover))
                : Image.asset(
                    asset,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                    filterQuality: FilterQuality.medium,
                  ),
          )
        : Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: radius),
            child: const ColorFiltered(colorFilter: _grey, child: PlixArt('s62-icon-slot', width: size * 0.7, height: size * 0.7)),
          );
    return PressScale(
      onTap: onTap,
      semanticLabel: '$name${current ? ', current' : meta.isEmpty ? '' : ', $meta'}',
      child: SizedBox(
        width: size,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                art,
                if (current) ...[
                  // The current icon's ring: a hair of page colour, then a thin near-black line (`.s62-tile.is-current`), at
                  // the app-icon tile's current-border width, not the 4 dp the first build used (Mikky: "the outline" read heavy).
                  Positioned(
                    left: -ring,
                    top: -ring,
                    right: -ring,
                    bottom: -ring,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(PlixRadius.control + ring),
                        border: Border.all(color: cs.inverseSurface, width: PlixC.appIconTileCurrentBorderWidth),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -PlixSpace.s4,
                    right: -PlixSpace.s4,
                    child: Container(
                      width: PlixSpace.s8,
                      height: PlixSpace.s8,
                      decoration: BoxDecoration(
                        color: cs.inverseSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: px.background, width: PlixSpace.s1),
                      ),
                      child: Icon(PlixIcons.tick, size: PlixIcon.sm, color: cs.onInverseSurface),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: PlixSpace.s4),
            Text(name, textAlign: TextAlign.center, style: PlixType.labelLarge.copyWith(color: earned ? px.ink : px.inkMuted)),
            if (meta.isNotEmpty)
              Text(
                meta,
                textAlign: TextAlign.center,
                style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
              ),
          ],
        ),
      ),
    );
  }
}

/// The appearance capsule (`.s62-cap`, s62.js wireCapsule): the chosen option grows to the free width with its label, the
/// others fold to icon-only, and the thumb rides the chosen one, all on one nav-lens-lead spring. Remove animations: it
/// snaps.
class _AppearanceSpringCapsule extends StatelessWidget {
  const _AppearanceSpringCapsule({required this.currentMode, required this.onModeChanged});

  final String currentMode; // 'light' | 'system' | 'dark'
  final ValueChanged<String> onModeChanged;

  static const _modes = [
    ('light', 'Light', PhosphorIconsRegular.sun, PhosphorIconsFill.sun),
    ('system', 'System', PhosphorIconsRegular.circleHalf, PhosphorIconsFill.circleHalf),
    ('dark', 'Dark', PhosphorIconsRegular.moon, PhosphorIconsFill.moon),
  ];

  static const double _slot = PlixSpace.s11;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final int sel = math.max(0, _modes.indexWhere((m) => m.$1 == currentMode));
    return Semantics(
      label: 'Appearance',
      container: true,
      child: Container(
        height: PlixSpace.s12,
        padding: const EdgeInsets.all(PlixSpace.s2),
        decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: BorderRadius.circular(PlixRadius.full)),
        child: LayoutBuilder(
          builder: (context, box) {
            final double extra = math.max(0, box.maxWidth - _slot * _modes.length);
            // p is the chosen option as a number; between two options both share the extra width.
            return SpringTo(
              to: sel.toDouble(),
              spring: PlixMotion.navLensLead,
              builder: (context, p, _) {
                double open(int i) => (1 - (p - i).abs()).clamp(0.0, 1.0);
                return Stack(
                  children: [
                    Positioned(
                      left: p * _slot,
                      top: 0,
                      bottom: 0,
                      width: _slot + extra,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: dark ? px.surfaceContainerHigh : px.surface,
                          borderRadius: BorderRadius.circular(PlixRadius.full),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final (i, m) in _modes.indexed)
                          _CapsuleOption(
                            width: _slot + extra * open(i),
                            open: open(i),
                            on: i == sel,
                            label: m.$2,
                            icon: i == sel ? m.$4 : m.$3,
                            onTap: () {
                              if (i != sel) onModeChanged(m.$1);
                            },
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _CapsuleOption extends StatelessWidget {
  const _CapsuleOption({required this.width, required this.open, required this.on, required this.label, required this.icon, required this.onTap});

  final double width;
  final double open;
  final bool on;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: PressFeel(
        onPress: (_) {},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: ClipRect(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: PlixIcon.lg, color: on ? px.ink : px.inkMuted),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: open,
                      child: Opacity(
                        opacity: open,
                        child: Padding(
                          padding: const EdgeInsets.only(left: PlixSpace.s4),
                          child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: PlixType.labelLarge.copyWith(color: px.ink)),
                        ),
                      ),
                    ),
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
