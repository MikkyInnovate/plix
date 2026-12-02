import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/press_feel.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_scale.dart';
import '../explore/widgets/loading/loading_kit.dart' show LoadSweep;
import '../guide/guide_progress.dart';
import '../guide/guide_tip.dart';
import '../../annotate/annotate.dart';

/// S50 · Top contributors, A · The stage (Mikky n037): an Orchid stage with engraved blocks, the one screen allowed that
/// colour, and a white sheet of ranks over its foot. Stage and sheet scroll as one page.
class S50LeaderboardScreen extends StatefulWidget {
  const S50LeaderboardScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S50LeaderboardScreen> createState() => _S50LeaderboardScreenState();
}

class _Row {
  const _Row({required this.person, required this.rank});
  final PlixProfile person;
  final int rank;

  String get points => '${PlixFormat.count(person.points)} ${PlixFormat.plural(person.points, 'pt', 'pts')}';
  String get helped => 'Helped ${PlixFormat.countNoun(person.helpedCount, 'student', 'students')}';
  String get meta => [if (person.university.isNotEmpty) person.university, helped].join(' · ');
}

enum _Phase { entrance, out, back, idle }

class _S50LeaderboardScreenState extends State<S50LeaderboardScreen> with SingleTickerProviderStateMixin {
  bool _allTime = false;

  // Mikky, 2026-12-01: Top just shows the school you picked (no switch); no school picked → everyone

  String get _school => widget.session.chosenUniversity.trim();

  /// "Obafemi Awolowo University" → "OAU" (skips of/the/and); a name with no spaces stays as it is.
  /// "Obafemi Awolowo University" → "OAU" for the podium (two lines of a long name crowded the block).
  static String _short(String name) {
    final words = name.split(RegExp(r'[\s,]+')).where((w) => w.isNotEmpty && !{'of', 'the', 'and', 'for'}.contains(w.toLowerCase())).toList();
    return words.length < 2 ? name : words.map((w) => w[0].toUpperCase()).join();
  }

  String get _schoolShort {
    final words = _school.split(RegExp(r'[\s,]+')).where((w) => w.isNotEmpty && !{'of', 'the', 'and', 'for'}.contains(w.toLowerCase())).toList();
    if (words.length < 2) return _school;
    return words.map((w) => w[0].toUpperCase()).join();
  }
  bool _shownAllTime = false;
  bool _loading = true;
  bool _failed = false;
  List<_Row> _rows = const [];

  late final AnimationController _c;
  _Phase _phase = _Phase.idle;
  final ScrollController _scroll = ScrollController();
  final GlobalKey _sheetKey = GlobalKey();

  /// 0 at rest, 1 the stage is moving under the clock, 2 the sheet has reached it.
  final ValueNotifier<int> _status = ValueNotifier(0);

  static const int _entranceMs = 1400, _outMs = 160, _backMs = 480;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this);
    _scroll.addListener(_syncStatus);
    widget.session.addListener(_onSession);
    _load();
    // the wall stays current (Mikky, 2026-12-01: "still old data"): a quiet re-read every 20 s and when the app returns.
    // Only while Top is the tab on screen (the shell turns TickerMode off for the others): see didChangeDependencies.
    _life = AppLifecycleListener(onResume: () {
      if (_visible) _load(quiet: true);
    });
  }

  Timer? _refresh;
  AppLifecycleListener? _life;
  bool _visible = false;
  DateTime _loadedAt = DateTime.now();
  int _loadSeq = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    if (visible == _visible) return;
    _visible = visible;
    _refresh?.cancel();
    _refresh = null;
    if (!visible) return;
    _refresh = Timer.periodic(const Duration(seconds: 20), (_) => _load(quiet: true));
    // back on Top after a while: catch up at once instead of waiting for the next tick
    if (DateTime.now().difference(_loadedAt) > const Duration(seconds: 20)) _load(quiet: true);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSession);
    _refresh?.cancel();
    _life?.dispose();
    _c.dispose();
    _scroll.dispose();
    _status.dispose();
    super.dispose();
  }

  String _loadedFor = '';

  /// What the wall was read for: the school's name and its id (either can change on Me → school).
  String get _schoolKey => '$_school|${widget.session.chosenInstitutionId}';

  void _onSession() {
    if (!mounted) return;
    setState(() {});
    // the school changed (Me → school): the wall is that school's now, so read it again (Mikky, 2026-12-01)
    if (_schoolKey != _loadedFor) _load();
  }

  void _syncStatus() {
    final box = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    final top = box != null && box.attached ? box.localToGlobal(Offset.zero).dy : double.infinity;
    _status.value = top < MediaQuery.paddingOf(context).top ? 2 : (_scroll.offset > 0 ? 1 : 0);
  }

  /// School name → institution id, for a phone that picked its school before ids were saved. Looked up once per name;
  /// '' = no such school in the list ("Not listed"), so nothing can have been published for it.
  final Map<String, String> _idByName = {};

  Future<String?> _institutionId() async {
    // By NAME first: the id saved at onboarding can come from the course catalogue and not match the id notes are
    // published under, which left OAU's wall empty (Mikky, 2026-12-01). The saved id is only the fallback.
    if (_school.isEmpty) return null; // no school picked: everyone
    final known = _idByName[_school];
    if (known != null) return known;
    final db = Supabase.instance.client;
    final hit = await db.from('institutions').select('id').eq('name', _school).limit(1).maybeSingle() ??
        await db.from('institutions').select('id').eq('short_name', _school).limit(1).maybeSingle();
    final byName = (hit?['id'] ?? '').toString();
    final saved = widget.session.chosenInstitutionId.trim();
    final id = byName.isNotEmpty ? byName : saved;
    annotateLog('top school "$_school" byName=$byName saved=$saved → $id');
    return _idByName[_school] = id;
  }

  /// One read of the wall for the period showing now. Points belong to the school the notes were PUBLISHED FOR, not the
  /// school on anyone's profile (Mikky, 2026-12-01), so this asks the server's `leaderboard` (ledger by the resource's
  /// school) instead of reading profiles. Only people with points > 0 come back (a thank-you wall, Mikky, 2026-11-30).
  Future<List<_Row>> _fetch(bool allTime) async {
    final institution = await _institutionId();
    if (institution != null && institution.isEmpty) return const []; // a school that isn't in the list: an empty wall
    final now = DateTime.now().toUtc();
    final res = await Supabase.instance.client.rpc('leaderboard', params: {
      'p_institution': institution,
      'p_since': allTime ? null : DateTime.utc(now.year, now.month).toIso8601String(),
      'p_limit': 50,
    });

    // every row is someone at the school you're looking at, so the label is that school (podium and rows)
    final label = _schoolShort;
    final items = <_Row>[];
    int rank = 1;
    for (final row in (res as List)) {
      final map = row as Map<String, dynamic>;
      final handle = (map['handle'] ?? '@contributor').toString();
      items.add(_Row(
        person: PlixProfile(
          handle: handle.startsWith('@') ? handle : '@$handle',
          emoji: (map['emoji'] ?? '🐝').toString(),
          colorId: (map['avatar_colour'] ?? 'butter').toString(),
          university: label,
          points: (map['points'] as num?)?.toInt() ?? 0,
          helpedCount: (map['helped'] as num?)?.toInt() ?? 0,
        ),
        rank: rank++,
      ));
    }
    return items;
  }

  Future<void> _load({bool quiet = false}) async {
    if (!mounted || (quiet && _loading)) return; // a re-read never cuts in on the load that's showing the spinner
    _loadedFor = _schoolKey;
    final seq = ++_loadSeq; // a slower, older read (e.g. before the school switch) never overwrites a newer one
    _loadedAt = DateTime.now();
    if (!quiet) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final items = await _fetch(_allTime);

      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _rows = items;
        _loading = false;
        _failed = false;
      });
      // The podium's entrance plays when the wall is loaded for you, not on every quiet 20 s re-read.
      if (!quiet) _run(_Phase.entrance);
    } catch (_) {
      if (quiet) return; // a failed background re-read keeps the wall that's showing
      if (mounted && seq == _loadSeq) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _run(_Phase phase) async {
    _phase = phase;
    if (MediaQuery.disableAnimationsOf(context)) {
      _phase = _Phase.idle;
      if (mounted) setState(() {});
      return;
    }
    _c.duration = Duration(milliseconds: switch (phase) { _Phase.entrance => _entranceMs, _Phase.out => _outMs, _ => _backMs });
    try {
      await _c.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    if (phase == _Phase.out) {
      // The other period's wall swaps in while the podium is down (it was asked for as the thumb moved). A second tap
      // during the wait asks again, so wait for the newest; a newer read (school change, 20 s re-read) wins over this one.
      List<_Row>? rows;
      var failed = false;
      while (_switching != null) {
        final (pending, seq) = _switching!;
        try {
          final got = await pending;
          if (seq == _loadSeq) (rows, failed) = (got, false);
        } catch (_) {
          if (seq == _loadSeq) failed = true;
        }
        if (!mounted) return;
        if (identical(_switching?.$1, pending)) _switching = null;
      }
      setState(() {
        if (rows != null) _rows = rows;
        if (failed) _failed = true;
        _shownAllTime = _allTime;
        if (failed) _phase = _Phase.idle;
      });
      if (failed) return;
      await _run(_Phase.back);
    } else {
      setState(() => _phase = _Phase.idle);
    }
  }

  /// The other period's read, started as the thumb moves, and its load number.
  (Future<List<_Row>>, int)? _switching;

  /// The thumb springs at once; the podium leaves and comes back in a short entrance (n045) with that period's wall
  /// (This month = points earned since the 1st, UTC; All time = every point).
  void _setPeriod(bool all) {
    if (all == _allTime) return;
    setState(() => _allTime = all);
    if (_loading || _failed || MediaQuery.disableAnimationsOf(context)) {
      setState(() => _shownAllTime = all);
      _load(); // no podium to swap: an ordinary load of the other period
      return;
    }
    _loadedAt = DateTime.now();
    final seq = ++_loadSeq; // any re-read already in flight is for the old period: it's dropped
    final pending = _fetch(all);
    pending.ignore(); // awaited by _run; a failure there is handled, never unhandled
    _switching = (pending, seq);
    if (_phase != _Phase.out) _run(_Phase.out);
  }

  // ---------- one piece's progress, in ms of the running phase ----------
  double get _ms => _c.value * (_c.duration?.inMilliseconds ?? 1);
  double _at(double start, double length, Curve curve) => curve.transform(((_ms - start) / length).clamp(0.0, 1.0));

  /// How far a block has sunk: 0 standing, 1.1 below the floor.
  double _sink(int order) => switch (_phase) {
        _Phase.entrance => 1.1 * (1 - _at(200.0 * order, 400, PlixMotion.sheetEnter.curve)),
        _Phase.out => 1.1 * _at(30.0 * order, 100, PlixMotion.sheetExit.curve),
        _Phase.back => 1.1 * (1 - _at(40.0 * order, 300, PlixMotion.sheetEnter.curve)),
        _Phase.idle => 0,
      };

  /// The Tag landing: 0 up and away, 1 settled (past 1 as it overshoots).
  double _land(int order) => switch (_phase) {
        _Phase.entrance => _at(200.0 * order + 400, 600, PlixMotion.stickerSettle.curve),
        _Phase.out => 1 - _at(0, 100, PlixMotion.sheetExit.curve),
        _Phase.back => _at(40.0 * order + 100, 300, PlixMotion.stickerSettle.curve),
        _Phase.idle => 1,
      };

  double _words(int order) => switch (_phase) {
        _Phase.entrance => _at(200.0 * order + 500, 200, Curves.linear),
        _Phase.out => 1 - _at(0, 100, Curves.linear),
        _Phase.back => _at(40.0 * order + 200, 100, Curves.linear),
        _Phase.idle => 1,
      };

  double get _list => switch (_phase) {
        _Phase.out => 1 - _at(0, 100, Curves.linear),
        _Phase.back => _at(0, 200, Curves.linear),
        _ => 1,
      };

  // the stage shows from the first contributor; empty places wait for the next ones (Mikky, 2026-12-01)
  bool get _hasPodium => _loading || (!_failed && _rows.isNotEmpty);

  _Row? get _mine {
    final me = widget.session.tagHandle;
    if (!widget.session.signedIn || me == null) return null;
    for (final r in _rows) {
      if (r.person.handle == me) return r;
    }
    return null;
  }

  void _openRow(_Row r) {
    if (r.person.handle == _mine?.person.handle) return context.go(R.s60);
    context.push('/leaderboard/profile/${r.person.handle.replaceAll('@', '')}');
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.paddingOf(context).top;
    final pinned = _pinned(context);
    return ValueListenableBuilder<int>(
      valueListenable: _status,
      builder: (context, status, page) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: status == 2 && !dark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: px.surface,
          body: Stack(
            children: [
              page!,
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: top,
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: PlixMotion.stateChange.duration,
                    curve: PlixMotion.stateChange.curve,
                    color: switch (status) {
                      2 => px.surface,
                      1 => PlixPalette.orchid900,
                      _ => PlixPalette.orchid900.withValues(alpha: 0),
                    },
                  ),
                ),
              ),
              if (pinned != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  // The dock is its own band: ranks end above it.
                  child: Container(
                    color: px.surface,
                    padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixNavDock.clearHeight(context) + PlixSpace.s4),
                    child: pinned,
                  ),
                ),
            ],
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          controller: _scroll,
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _stage(context, top),
                Transform.translate(
                  offset: const Offset(0, -PlixSpace.s8),
                  child: Container(
                    key: _sheetKey,
                    padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, 0),
                    decoration: BoxDecoration(
                      color: px.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
                    ),
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, child) => Opacity(opacity: _list, child: child),
                      child: _sheetBody(context),
                    ),
                  ),
                ),
                SizedBox(height: PlixNavDock.listBottomPad(context) + (pinned == null ? 0 : PlixSpace.s13)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- the stage ----------
  Widget _stage(BuildContext context, double top) {
    return ColoredBox(
      color: PlixPalette.orchid900,
      child: CustomPaint(
        painter: _hasPodium ? const _BeamPainter() : null,
        child: Padding(
          padding: EdgeInsets.only(top: top, bottom: _hasPodium ? 0 : PlixSpace.s11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: PlixSpace.s12),
                child: Padding(
                  padding: const EdgeInsets.only(left: PlixSpace.insetScreen, right: PlixSpace.s3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(_school.isEmpty ? 'Top contributors' : 'Top at $_schoolShort', style: PlixType.headlineMedium.copyWith(color: PlixTheme.of(context).onBrand)),
                        ),
                      ),
                      GuideTipAnchor(
                        place: GuidePlace.top,
                        child: IconButton(
                          tooltip: 'How points work',
                          onPressed: () => context.push(R.s51),
                          icon: Icon(PlixIcons.info, color: PlixTheme.of(context).onBrand),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s10), // more air above the #1 Tag (Mikky, 2026-12-01: "too close")
                child: Column(
                  children: [
                    PlixSegmented<bool>(
                      segments: const [PlixSegment(value: false, label: 'This month'), PlixSegment(value: true, label: 'All time')],
                      selected: _allTime,
                      onChanged: _setPeriod,
                    ),
                  ],
                ),
              ),
              if (_hasPodium) _podium(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _podium(BuildContext context) {
    Widget col(int n) => Expanded(flex: n == 1 ? 134 : 122, child: _column(context, n));
    return Semantics(
      label: _loading ? 'Loading top contributors' : 'Top 3',
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [col(2), col(1), col(3)]),
        ),
      ),
    );
  }

  Widget _column(BuildContext context, int n) {
    final on = PlixTheme.of(context).onBrand;
    final int order = 3 - n; // 3 rises first, 1 last
    final double face = const {1: 214.0, 2: 170.0, 3: 134.0}[n]!;
    final r = _loading || n > _rows.length ? null : _rows[n - 1];
    final double words = _words(order), land = _land(order);
    Widget skel(double w, double h, double radius) =>
        Container(width: w, height: h, decoration: BoxDecoration(color: PlixPalette.orchid800, borderRadius: BorderRadius.circular(radius)));

    final who = Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s2, 0, PlixSpace.s2, PlixSpace.s4),
      child: r == null && !_loading
          // an open place on the stage (fewer than 3 contributors so far): an empty Tag outline, waiting for someone
          ? Column(children: [
              Container(
                width: PlixSpace.s12,
                height: PlixSpace.s12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(PlixRadius.tag(PlixSpace.s12)),
                  border: Border.all(color: PlixPalette.orchid400, width: PlixC.menuBorderWidth * 2),
                ),
              ),
              const SizedBox(height: PlixSpace.s4),
              Text('Open spot', style: PlixType.bodySmall.copyWith(color: PlixPalette.orchid200)),
            ])
          : r == null
          ? Column(children: [skel(PlixSpace.s12, PlixSpace.s12, PlixRadius.tag(PlixSpace.s12)), const SizedBox(height: PlixSpace.s4), skel(PlixSpace.s14, PlixSpace.s5, PlixRadius.thumbnail)])
          : Column(
              children: [
                Opacity(
                  opacity: land.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, -PlixSpace.s9 * (1 - land)),
                    child: Transform.scale(
                      scale: 0.7 + 0.3 * land,
                      child: PlixTagAvatar(
                        emoji: r.person.emoji,
                        color: PlixTagColors.byId(r.person.colorId),
                        handle: r.person.handle,
                        size: n == 1 ? 72 : PlixSpace.s12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: PlixSpace.s4),
                Opacity(
                  opacity: words,
                  child: Column(
                    children: [
                      Text('Thank you,', style: PlixType.bodySmall.copyWith(color: PlixPalette.orchid200)),
                      const SizedBox(height: PlixSpace.s1),
                      Text(
                        r.person.handle,
                        textAlign: TextAlign.center,
                        style: (n == 1 ? PlixType.titleMedium : PlixType.titleSmall).copyWith(color: on),
                      ),
                      const SizedBox(height: PlixSpace.s1),
                      Text(r.points, style: PlixType.labelMedium.copyWith(color: on, fontFeatures: PlixType.tabular)),
                    ],
                  ),
                ),
              ],
            ),
    );

    final meta = PlixType.bodySmall.copyWith(color: PlixPalette.orchid100);
    // A sunk block is hidden by the floor it sinks into.
    final block = ClipRect(
      child: FractionalTranslation(
      translation: Offset(0, _sink(order)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipPath(
            clipper: _TopClip(n),
            child: Container(height: PlixSpace.s5, color: n == 1 ? PlixPalette.orchid300 : PlixPalette.orchid500),
          ),
          Container(
            constraints: BoxConstraints(minHeight: face),
            padding: const EdgeInsets.fromLTRB(PlixSpace.s2, PlixSpace.s3, PlixSpace.s2, PlixSpace.s9),
            color: n == 1 ? PlixPalette.orchid600 : PlixPalette.orchid700,
            child: r == null
                ? null
                : Column(
                    children: [
                      Text(
                        '$n',
                        style: PlixType.displayLarge.copyWith(
                          color: on,
                          fontSize: n == 1 ? PlixType.displayLarge.fontSize! * 1.5 : null,
                          height: n == 1 ? 1.05 : null,
                          fontFeatures: PlixType.tabular,
                          shadows: const [Shadow(color: PlixPalette.orchid800, offset: Offset(0, 1))],
                        ),
                      ),
                      if (r.person.university.isNotEmpty) Text(_short(r.person.university), textAlign: TextAlign.center, style: meta),
                      const SizedBox(height: PlixSpace.s1),
                      Text(r.helped, textAlign: TextAlign.center, style: meta),
                    ],
                  ),
          ),
        ],
      ),
      ),
    );

    final col = Column(mainAxisSize: MainAxisSize.min, children: [who, block]);
    if (r == null) return ExcludeSemantics(child: col);
    return Semantics(
      button: true,
      label: _thanks(r),
      excludeSemantics: true,
      sortKey: OrdinalSortKey(n.toDouble()),
      onTap: () => _openRow(r),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _openRow(r), child: col),
    );
  }

  String _thanks(_Row r) =>
      'Rank ${r.rank}, ${r.person.handle}, ${PlixFormat.countNoun(r.person.points, 'point', 'points')}, ${r.meta}. Thank you, ${r.person.handle}';

  // ---------- the sheet ----------
  Widget _sheetBody(BuildContext context) {
    final px = PlixTheme.of(context);
    // loading look A (Mikky's pick, 2026-12-01): the rows' own shapes under one calm sweep, as on Explore
    if (_loading) return LoadSweep(child: Column(children: [for (var i = 0; i < 6; i++) const PlixSkeletonRow()]));
    if (_failed) {
      return PlixState(
        headline: 'The leaderboard didn’t load.',
        body: 'Check your connection, then try again.',
        actions: [PlixQuietButton(icon: PlixIcons.refresh, label: 'Retry', onTap: _load)],
      );
    }
    if (_rows.isEmpty) {
      // Nobody has a point yet (Mikky, 2026-11-30: say so plainly, and that you can be first).
      return PlixState(
        artWidget: (w) => _EmptyWall(width: w, session: widget.session),
        headline: _shownAllTime ? 'No contributors yet.' : 'No contributors this month yet.',
        body: 'Share your notes. Each one earns a point when 5 people open it.',
        actions: [PlixQuietButton(icon: PlixIcons.navLibrary, label: 'Open Library', onTap: () => context.go(R.s10))],
      );
    }
    final rest = _rows.length > 3 ? _rows.sublist(3) : const <_Row>[];
    return Column(
      children: [
        Container(
          width: PlixSpace.s11,
          height: PlixSpace.s2,
          margin: const EdgeInsets.only(bottom: PlixSpace.s4),
          decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
        ),
        for (final (i, r) in rest.indexed) ...[
          if (i > 0) const SizedBox(height: PlixSpace.s3),
          _RankRow(row: r, you: r.person.handle == _mine?.person.handle, label: _thanks(r), onTap: () => _openRow(r)),
        ],
        // a short wall (3 or fewer): the sheet isn't left blank — your own row, then the open places
        // (Mikky, 2026-12-01: "my name should be shown there")
        if (rest.isEmpty) ...[
          if (_mine != null)
            _RankRow(row: _mine!, you: true, label: _thanks(_mine!), onTap: () => _openRow(_mine!)),
          if (_rows.length < 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.s2, PlixSpace.s5, PlixSpace.s2, PlixSpace.s2),
              child: Text(
                '#${_rows.length + 1} is open. Share a note${_school.isEmpty ? '' : ' at $_schoolShort'} and take it.',
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
            ),
        ],
      ],
    );
  }

  // ---------- the dock: your row, or the invitation ----------
  Widget? _pinned(BuildContext context) {
    if (_loading || _failed || _rows.isEmpty) return null;
    final px = PlixTheme.of(context);
    final title = PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular);
    final s = widget.session;
    final mine = _mine;
    if (mine != null && mine.rank <= 10) return null; // already in the list
    final decoration = BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card));
    if (!s.signedIn) {
      return Container(
        padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s2, PlixSpace.s2, PlixSpace.s2),
        decoration: decoration,
        child: Row(
          children: [
            const PlixArt('s50-guest', width: PlixSpace.s10, height: PlixSpace.s10),
            const SizedBox(width: PlixSpace.s4),
            Expanded(child: Text('Share your notes to join the thank-you wall.', style: title)),
            TextButton(
              onPressed: () => context.go(R.s10),
              style: TextButton.styleFrom(overlayColor: Colors.transparent),
              child: const Text('Go to Library'),
            ),
          ],
        ),
      );
    }
    return PressScale(
      onTap: () => context.go(mine == null ? R.s10 : R.s60),
      child: Container(
        constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5, vertical: PlixSpace.s3),
        decoration: decoration,
        child: Row(
          children: [
            PlixTagAvatar(
              emoji: s.tagEmoji ?? '',
              color: PlixTagColors.byId(s.tagColour ?? 'butter'),
              handle: s.tagHandle ?? '',
              size: PlixSpace.s9,
            ),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: Text(
                mine == null ? 'Share your notes to join the thank-you wall.' : 'You · #${PlixFormat.count(mine.rank)} · ${mine.points} 🎉',
                style: title,
              ),
            ),
            Icon(PlixIcons.chev, size: PlixIcon.md, color: px.inkMuted),
          ],
        ),
      ),
    );
  }
}

/// The empty wall (05b s50-empty-month) without the example @ade Tag it was drawn with: a member's own Tag goes into the
/// first place instead, a guest sees the empty places. The drawing's Tag is its last group, so it is cut off the file.
class _EmptyWall extends StatefulWidget {
  const _EmptyWall({required this.width, required this.session});

  final double width;
  final AppSession session;

  @override
  State<_EmptyWall> createState() => _EmptyWallState();
}

class _EmptyWallState extends State<_EmptyWall> {
  static const String _tag = '<g transform="translate(112 84) rotate(-16)">';
  static final RegExp _sheet = RegExp(r'<g><rect x="8" y="8"[^>]*rx="22"[^>]*/></g>'); // the Orchid backing sheet, as PlixArt
  static final Map<bool, String> _cache = {};
  String? _svg;
  bool? _dark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark == _dark) return;
    _dark = dark;
    _svg = _cache[dark];
    if (_svg != null) return;
    rootBundle.loadString('assets/images/illustrations/s50-empty-month${dark ? '-dark' : ''}.svg').then((raw) {
      final at = raw.indexOf(_tag);
      final svg = _cache[dark] = (at < 0 ? raw : '${raw.substring(0, at)}</svg>').replaceFirst(_sheet, '');
      if (mounted && _dark == dark) setState(() => _svg = svg);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final w = widget.width;
    final h = w * 220 / 312; // the drawing's own box
    final handle = s.signedIn ? s.tagHandle : null;
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (_svg != null) Positioned.fill(child: SvgPicture.string(_svg!)),
            if (handle != null)
              // Where the drawing's Tag sat: centred on (112, 84), leaning 16 deg, 40 of 312 tall.
              Positioned(
                left: w * 112 / 312,
                top: h * 84 / 220,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -0.5),
                  child: Transform.rotate(
                    angle: PlixTilt.tagRadians,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: w * 0.5),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MediaQuery.withNoTextScaling(
                          child: PlixTagSticker(
                            emoji: s.tagEmoji ?? '',
                            handle: handle,
                            color: PlixTagColors.byId(s.tagColour ?? 'butter'),
                            scale: w * 40 / 312 / PlixC.tagChipHeight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rank 4 and down. Under a press the row gives and its Tag leans in.
class _RankRow extends StatefulWidget {
  const _RankRow({required this.row, required this.you, required this.label, required this.onTap});

  final _Row row;
  final bool you;
  final String label;
  final VoidCallback onTap;

  @override
  State<_RankRow> createState() => _RankRowState();
}

class _RankRowState extends State<_RankRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final r = widget.row;
    final press = _down && !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: PressFeel(
        onPress: (v) => setState(() => _down = v),
        child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: press ? 0.98 : 1,
          duration: PlixDurations.fast,
          curve: PlixEasing.standard,
          child: Container(
            constraints: const BoxConstraints(minHeight: PlixSpace.listRowTwoLineMin),
            padding: const EdgeInsets.fromLTRB(PlixSpace.s4, PlixSpace.s4, PlixSpace.s5, PlixSpace.s4),
            decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: PlixSpace.s11),
                  child: Text(
                    PlixFormat.count(r.rank),
                    textAlign: TextAlign.center,
                    style: PlixType.displayMedium.copyWith(
                      color: px.inkMuted,
                      fontWeight: FontWeight.w400,
                      height: 1,
                      fontFeatures: PlixType.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
                AnimatedRotation(
                  turns: press ? PlixTilt.tagDegrees * 0.75 / 360 : 0,
                  duration: PlixMotion.stickerSettle.duration,
                  curve: PlixMotion.stickerSettle.curve,
                  child: AnimatedScale(
                    scale: press ? 1.08 : 1,
                    duration: PlixMotion.stickerSettle.duration,
                    curve: PlixMotion.stickerSettle.curve,
                    child: PlixTagAvatar(
                      emoji: r.person.emoji,
                      color: PlixTagColors.byId(r.person.colorId),
                      handle: r.person.handle,
                      size: PlixSpace.s10,
                    ),
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        widget.you
                            ? const TextSpan(text: 'You 🎉')
                            : TextSpan(children: [
                                TextSpan(text: 'Thank you, ', style: TextStyle(color: px.inkMuted, fontWeight: FontWeight.w400)),
                                TextSpan(text: r.person.handle),
                              ]),
                        style: PlixType.titleMedium.copyWith(color: px.ink),
                      ),
                      Text(r.meta, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
                Text(r.points, style: PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// The flat beam and the darker floor.
class _BeamPainter extends CustomPainter {
  const _BeamPainter();

  static const double _floor = 150, _beam = 330;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final double left = (size.width - _beam) / 2;
    canvas.drawPath(
      Path()
        ..moveTo(left + _beam * 0.44, 0)
        ..lineTo(left + _beam * 0.56, 0)
        ..lineTo(left + _beam, size.height)
        ..lineTo(left, size.height)
        ..close(),
      Paint()..color = PlixPalette.orchid800,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, math.max(0, size.height - _floor), size.width, _floor),
      Paint()..color = PlixPalette.orchid950,
    );
  }

  @override
  bool shouldRepaint(_BeamPainter old) => false;
}

class _TopClip extends CustomClipper<Path> {
  const _TopClip(this.n);
  final int n;

  @override
  Path getClip(Size s) {
    final double l = switch (n) { 1 => 0.1, 2 => 0.12, _ => 0 };
    final double r = switch (n) { 1 => 0.9, 2 => 1, _ => 0.88 };
    return Path()
      ..moveTo(0, s.height)
      ..lineTo(s.width, s.height)
      ..lineTo(s.width * r, 0)
      ..lineTo(s.width * l, 0)
      ..close();
  }

  @override
  bool shouldReclip(_TopClip old) => old.n != n;
}
