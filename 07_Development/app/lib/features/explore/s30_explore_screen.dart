import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../annotate/annotate.dart';
import '../../core/config/supabase_config.dart';
import '../../core/services/catalogue_service.dart';
import '../../core/services/drive_link.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_state.dart';
import '../../ui/unfold.dart';
import '../capture/drive_import_screen.dart';
import '../guide/guide_card.dart';
import '../guide/guide_progress.dart';
import '../guide/guide_tip.dart';
import '../video/focus_player_screen.dart';
import '../video/youtube_link.dart';
import 'widgets/copied_video_card.dart';
import 'widgets/course_cluster_card.dart';
import 'widgets/loading/explore_loading.dart';
import 'widgets/loading/loading_kit.dart';
import 'widgets/plix_material_card.dart';
import 'widgets/resource_type_counts.dart';
import 'widgets/typing_hint.dart';
import 'widgets/video_playlist.dart';
import 'widgets/results_filter_bar.dart' show FilterChipFace;

/// S30 · Explore home, the Course wall (Mikky n025 A; a course opens under its row, n044 A).
/// Loads live courses from the course catalogue based on the student's chosen
/// University → Faculty → Department → Level.
/// Courses without public files show "Coming soon".
class S30ExploreScreen extends StatefulWidget {
  const S30ExploreScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S30ExploreScreen> createState() => _S30ExploreScreenState();
}

class _S30ExploreScreenState extends State<S30ExploreScreen> {
  List<CourseClusterItem> _courses = [];
  bool _loadingCourses = true;

  /// The wall as it was last time on this phone, for the loading state (C shows it at once).
  List<CourseClusterItem>? _wallGuess;

  /// Test builds: the loading-look picker is replaying the loading state.
  bool _replaying = false;
  final ReplayTimer _replay = ReplayTimer();

  List<PlixResource> _forYouResources = [];
  List<PlixResource> _popularResources = [];
  List<PlixResource> _newResources = [];

  bool _shelvesFailed = false;

  final ScrollController _scroll = ScrollController();

  /// Around the search field, so the guide's "Search a course" can put the cursor in it.
  final FocusNode _searchFocus = FocusNode(canRequestFocus: false, skipTraversal: true);
  final Map<String, GlobalKey> _tileKeys = {};
  final List<GlobalKey> _slotKeys = [GlobalKey(), GlobalKey()];

  String? _selectedCourseCode;
  String _lastInstId = '';
  String _lastDeptId = '';
  String _lastDept = '';
  String _lastLevel = '';
  String _lastSemester = '';

  @override
  void initState() {
    super.initState();
    _loadLiveCatalogue();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    _replay.cancel();
    _scroll.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.session.chosenInstitutionId != _lastInstId ||
        widget.session.chosenDepartmentId != _lastDeptId ||
        widget.session.chosenDepartment != _lastDept ||
        widget.session.chosenLevel != _lastLevel ||
        widget.session.chosenSemester != _lastSemester) {
      _loadLiveCatalogue();
    }
  }

  /// Bumped per catalogue load: a slower answer for picks since changed never overwrites the newer wall.
  int _wallRun = 0;

  Future<void> _loadLiveCatalogue() async {
    final run = ++_wallRun;
    _lastInstId = widget.session.chosenInstitutionId;
    _lastDeptId = widget.session.chosenDepartmentId;
    _lastDept = widget.session.chosenDepartment;
    _lastLevel = widget.session.chosenLevel;
    _lastSemester = widget.session.chosenSemester;
    setState(() => _loadingCourses = true);
    final memoryKey = ExploreWallMemory.keyOf(_lastInstId, _lastDeptId, _lastDept, _lastLevel);
    _wallGuess = null;
    ExploreWallMemory.read(memoryKey).then((g) {
      if (mounted && _loadingCourses && g != null) setState(() => _wallGuess = g);
    });

    try {
      final catalogueCourses = await CatalogueService.instance.getCourses(
        departmentId: widget.session.chosenDepartmentId,
        departmentName: widget.session.chosenDepartment,
        level: widget.session.chosenLevel,
        institutionId: widget.session.chosenInstitutionId,
        semester: widget.session.chosenSemester,
      );

      if (run != _wallRun) return;
      final items = catalogueCourses.map((c) => c.toClusterItem(subject: widget.session.chosenDepartment)).toList();
      ExploreWallMemory.write(memoryKey, items);

      if (mounted) {
        setState(() {
          _courses = items;
          _loadingCourses = false;
          _selectedCourseCode = null; // nothing is open until the student opens it (S30 n044 A)
        });
      }
    } catch (_) {
      if (run != _wallRun) return;
      if (mounted) {
        setState(() => _loadingCourses = false);
      }
    }
    if (run != _wallRun) return;

    // Load live shelves tailored to the student's selected university and courses
    await _loadLiveShelves();
  }

  Future<void> _loadLiveShelves() async {
    final instId = widget.session.chosenInstitutionId;
    if (instId.isEmpty) return;
    _shelvesFailed = false;

    try {
      // Query live granted resources strictly for the student's chosen university
      final lvl = CatalogueService.normaliseLevel(widget.session.chosenLevel);
      var q = SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, level, page_count, size_bytes, thumb_path, published_at, pdf_path')
          .eq('status', 'live')
          .eq('permission', 'granted')
          .eq('institution_id', instId);
      // filter by level in the query: the school's 40 newest were often other levels, which left the shelves empty
      if (lvl.isNotEmpty) q = q.eq('level', lvl);
      final res = await q.order('published_at', ascending: false).limit(60);

      final rawList = (res as List).map((row) {
        final r = row as Map<String, dynamic>;
        final rawType = r['type'] as String? ?? 'lecture_notes';
        final sizeBytes = r['size_bytes'] as int? ?? 1048576;
        final rawTitle = r['title'] as String? ?? 'Study Document';
        final courseCode = r['course_code_display'] as String? ?? '';
        final level = r['level'] as String? ?? '100';

        return PlixResource(
          id: r['id'] as String? ?? '',
          title: rawTitle,
          type: rawType,
          university: widget.session.chosenUniversity,
          mb: double.parse((sizeBytes / (1024 * 1024)).toStringAsFixed(2)),
          pages: r['page_count'] as int? ?? 1,
          by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
          courseCode: courseCode,
          level: level,
          status: 'live',
          filePath: r['pdf_path'] as String? ?? '',
        );
      }).where((res) {
        // Exclude unsorted or unknown items
        final c = res.courseCode.toUpperCase();
        final t = res.title.toUpperCase();
        return !c.contains('UNSORTED') && !t.contains('UNSORTED') && !t.contains('UNKNOWN') && c.isNotEmpty;
      }).toList();

      if (rawList.isEmpty) {
        if (mounted) {
          setState(() {
            _forYouResources = [];
            _popularResources = [];
            _newResources = [];
          });
        }
        return;
      }

      // Identify student's active course codes and level digit
      final userCourseCodes = _courses.map((c) => c.code.replaceAll(' ', '').toUpperCase()).toSet();
      final userLevel = widget.session.chosenLevel.replaceAll(RegExp(r'[^0-9]'), '');

      // "For you": prioritize resources that belong to student's courses or level at their university
      final matchingCourses = rawList.where((r) {
        final norm = r.courseCode.replaceAll(' ', '').toUpperCase();
        return userCourseCodes.contains(norm);
      }).toList();

      // Then the same level in the same subject (BCH 3xx for a Part 3 biochemist). Nothing from other levels or subjects.
      String prefix(String code) => RegExp(r'^[A-Z]+').firstMatch(code)?.group(0) ?? '';
      String digit(String level) => RegExp(r'[1-9]').firstMatch(level)?.group(0) ?? '';
      final userPrefixes = userCourseCodes.map(prefix).where((p) => p.isNotEmpty).toSet();
      final userDigit = digit(userLevel);
      final matchingLevel = rawList.where((r) {
        final norm = r.courseCode.replaceAll(' ', '').toUpperCase();
        if (userCourseCodes.contains(norm)) return false;
        final codeDigit = RegExp(r'\d').firstMatch(norm)?.group(0) ?? '';
        return userDigit.isNotEmpty && userPrefixes.contains(prefix(norm)) && (codeDigit == userDigit || digit(r.level) == userDigit);
      }).toList();

      final forYou = [...matchingCourses, ...matchingLevel].take(10).toList();

      // "Popular this week" and "New": the student's school, at their level only (no Part 1 notes for Part 4).
      final atLevel = userDigit.isEmpty
          ? rawList
          : rawList.where((r) {
              final codeDigit = RegExp(r'\d').firstMatch(r.courseCode)?.group(0) ?? '';
              return codeDigit == userDigit || digit(r.level) == userDigit;
            }).toList();
      final popularList = atLevel.take(10).toList();
      final newList = atLevel.take(10).toList();

      if (mounted) {
        setState(() {
          _forYouResources = forYou;
          _popularResources = popularList;
          _newResources = newList;
        });
      }
    } catch (_) {
      // Offline or query failed: live shelves stay empty (no mock data)
      if (mounted) setState(() => _shelvesFailed = true);
    }
  }

  /// The wall is two bands, so the notes open under the row that was tapped: the tall tile and two beside it, then two more.
  static const int _band = 3;
  static const int _wallSize = 5;

  /// See all on the wall lists every course here, not a search for the course name (Mikky, 2026-11-30).
  bool _wallOpen = false;

  /// The type shown in each opened course (Mikky, 2026-12-01: "where do they see the past questions?"). Default: all.
  final Map<String, String> _slotType = {};

  List<CourseClusterItem> get _wall => _courses.take(_wallSize).toList();
  List<CourseClusterItem> _bandItems(int b) => b == 0 ? _wall.take(_band).toList() : _wall.skip(_band).toList();

  CourseClusterItem? _openIn(int b) {
    for (final c in _bandItems(b)) {
      if (c.code == _selectedCourseCode) return c;
    }
    return null;
  }

  bool get _firstYear => widget.session.chosenLevel.replaceAll(RegExp(r'[^0-9]'), '').startsWith('1');

  String get _wallTitle => _firstYear ? 'Fresher shelf' : 'Your courses';

  String get _wallSub {
    final level = widget.session.chosenLevel.trim();
    final m = RegExp(r'^(\d)00\s*level$', caseSensitive: false).firstMatch(level);
    final what = m != null ? '${m.group(1)}00-level' : level;
    return what.isEmpty ? 'Courses, shared by students' : '$what courses, shared by students';
  }

  void _onToggleCourse(String code) {
    setState(() => _selectedCourseCode = _selectedCourseCode == code ? null : code);
  }

  /// Keeps the tile in place and brings its notes above Scan; never so far that the tile leaves the screen.
  void _glideTo(int band, String code, double height) {
    if (!_scroll.hasClients || _selectedCourseCode != code) return;
    final tile = _tileKeys[code]?.currentContext?.findRenderObject() as RenderBox?;
    final slot = _slotKeys[band].currentContext?.findRenderObject() as RenderBox?;
    if (tile == null || slot == null || !tile.attached || !slot.attached) return;
    final top = MediaQuery.paddingOf(context).top + PlixC.appBarHeight + PlixSpace.s4;
    final fold = MediaQuery.sizeOf(context).height - PlixNavDock.listBottomPad(context, scan: true) - PlixSpace.s4;
    final double tileMax = _scroll.offset + tile.localToGlobal(Offset.zero).dy - top;
    final double want = _scroll.offset + slot.localToGlobal(Offset.zero).dy + height - fold;
    final double y = want.clamp(0, tileMax < 0 ? 0 : tileMax);
    if (y <= _scroll.offset) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(y);
    } else {
      // A finger on the list takes over.
      _scroll.animateTo(y, duration: PlixMotion.sheetEnter.duration, curve: PlixMotion.sheetEnter.curve);
    }
  }

  /// Test builds only (`annotateOn`): a long-press on the large title moves to the next loading look (A → B → C) and
  /// replays it for 3 s over the real content. Release builds keep A.
  void _pickLoadingLook() {
    if (!cycleLoadingLook(context)) return;
    setState(() => _replaying = true);
    _replay.start(() {
      if (mounted) setState(() => _replaying = false);
    });
  }

  void _onSelectMaterial(PlixResource resource) {
    context.push('/explore/r/${resource.id}');
  }

  void _results([String query = '']) {
    // A YouTube link typed or pasted into search opens the focus player, not a search for it.
    final link = YoutubeLink.parse(query);
    if (link != null) {
      context.push(FocusPlayerScreen.location(link));
      return;
    }
    // A Google Drive link brings the material in ("From Google Drive"), instead of searching for the link's text.
    if (DriveLink.parse(query) != null) {
      context.push(DriveImportScreen.location(query.trim()));
      return;
    }
    context.push(query.trim().isEmpty ? R.s31 : '${R.s31}?q=${Uri.encodeComponent(query.trim())}');
  }

  void _search(String query) {
    if (query.trim().isNotEmpty) GuideProgress.instance.markDone(GuideStep.search);
    _results(query);
  }

  /// The guide's "Search a course": the cursor in search, at the top.
  void _guideSearch() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _searchFocus.descendants.where((n) => n.canRequestFocus).firstOrNull?.requestFocus();
  }

  /// The guide's "Open a note": the first course on the wall opens under its tile.
  void _guideOpenNote() {
    if (_wall.isEmpty) return _results();
    if (_selectedCourseCode != _wall.first.code) _onToggleCourse(_wall.first.code);
  }

  /// The first question the person hasn't answered, so Explore asks instead of guessing (S30 finish card).
  String? get _missingPick {
    final s = widget.session;
    if (s.chosenDepartment.trim().isEmpty) return '${R.s02}?edit=1';
    if (s.chosenUniversity.trim().isEmpty) return '${R.s04}?edit=1';
    if (s.chosenLevel.trim().isEmpty) return '${R.s08}?edit=1';
    return null;
  }

  bool get _nothingLoaded => _courses.isEmpty && _forYouResources.isEmpty && _popularResources.isEmpty && _newResources.isEmpty;

  @override
  Widget build(BuildContext context) {
    final Widget list = CustomScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const PlixLargeTitleAppBar(title: 'Explore'),
        // the first-time guide, version C (09_Launch/picks/onboarding-guide.html): hidden once done or put away
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: GuideCard(onSearch: _guideSearch, onOpenNote: _guideOpenNote),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, 0, PlixSpace.insetScreen, PlixSpace.s2),
            // the placeholder types out what search can do, including a YouTube link (replaces the paste line)
            child: Focus(
              focusNode: _searchFocus,
              child: GuideTipAnchor(
                place: GuidePlace.explore,
                delay: const Duration(milliseconds: 1200), // after the launch moment
                child: TypingHint(
                  lines: [
                    if (_courses.isNotEmpty) '${_courses.first.code}…' else 'Course code…',
                    'A topic, like enzymes…',
                    'Past questions 2024…',
                    'Or paste a YouTube link…',
                    'Or paste a Google Drive link…',
                  ],
                  builder: (context, hint) => PlixSearchField(hint: hint, filled: true, onSubmitted: _search),
                ),
              ),
            ),
          ),
        ),
        // smart paste: a link on the clipboard offers the focus player, without iOS's paste banner (Mikky, 2026-12-01)
        const SliverToBoxAdapter(
          child: Padding(padding: EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen), child: CopiedVideoCard()),
        ),
        SliverToBoxAdapter(child: _body(context)),
        SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context, scan: true))),
      ],
    );
    return Scaffold(
      backgroundColor: PlixTheme.of(context).background,
      body: !annotateOn
          ? list
          : Stack(
              children: [
                list,
                // The loading-look picker, over the large title (the DS app bar takes no gestures). Test builds only.
                Positioned(
                  top: MediaQuery.paddingOf(context).top,
                  left: 0,
                  width: MediaQuery.sizeOf(context).width * 0.6,
                  height: PlixC.appBarHeight,
                  child: GestureDetector(behavior: HitTestBehavior.translucent, onLongPress: _pickLoadingLook),
                ),
              ],
            ),
    );
  }

  Widget _body(BuildContext context) {
    final look = loadingLook.value;
    final bool loading = _loadingCourses || _replaying;
    return LoadSwitch(
      loading: loading,
      look: look,
      loader: ExploreLoading(
        key: ValueKey(look),
        look: look,
        wallTitle: _wallTitle,
        wallSub: _wallSub,
        subjectArt: PlixCatalogueCourse.stickerForSubject(widget.session.chosenDepartment),
        guess: _replaying && _courses.isNotEmpty ? _courses.take(_wallSize).toList() : _wallGuess,
      ),
      child: loading ? const SizedBox.shrink() : _loaded(context),
    );
  }

  Widget _loaded(BuildContext context) {
    final missing = _missingPick;
    if (_nothingLoaded && missing == null && _shelvesFailed) return _errorState(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlixSpace.s8),
        if (missing != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: PlixPromptCard(
              art: 's30-finish-picks',
              title: 'Finish your picks to see better matches.',
              actionLabel: 'Continue',
              onAction: () => context.push(missing),
            ),
          )
        else if (_wall.isNotEmpty)
          _wallSection(context)
        else
          _comingSoonState(context),
        if (missing == null) _shelf(context, 'For you', _forYouResources, empty: _wall.isEmpty ? null : 'Notes for your courses are coming soon.'),
        // grouped by course, not a flat list of topics (Mikky, 2026-11-30: "it should categorise by courses")
        _courseShelf(context, 'Popular this week', _popularResources, byCount: true),
        _courseShelf(context, 'New', _newResources),
      ],
    );
  }

  Widget _seeAll(BuildContext context, String of, VoidCallback onTap, {String label = 'See all'}) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: PlixTheme.of(context).inkMuted,
          overlayColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5),
        ),
        child: Semantics(label: '$label: $of', excludeSemantics: true, child: Text(label)),
      );

  Widget _head(BuildContext context, String title, VoidCallback? onAll, {Widget? lead, String allLabel = 'See all'}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: PlixSpace.insetScreen, end: PlixSpace.s2),
      child: Row(
        children: [
          Expanded(
            child: lead ?? Semantics(header: true, child: Text(title, style: PlixType.titleLarge.copyWith(color: PlixTheme.of(context).ink))),
          ),
          if (onAll != null) _seeAll(context, title, onAll, label: allLabel),
        ],
      ),
    );
  }

  Widget _wallSection(BuildContext context) {
    final px = PlixTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(
          context,
          _wallTitle,
          _courses.length > _wallSize ? () => setState(() => _wallOpen = !_wallOpen) : null,
          allLabel: _wallOpen ? 'Show less' : 'See all',
          lead: Row(
            children: [
              const PlixArt('books-shelf-sticker', width: PlixSpace.s14, height: PlixSpace.s10),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text(_wallTitle, style: PlixType.titleLarge.copyWith(color: px.ink))),
                    Text(_wallSub, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PlixSpace.s5),
        for (final b in [0, 1])
          if (_bandItems(b).isNotEmpty) ...[
            if (b == 1) const SizedBox(height: PlixSpace.s4),
            Padding(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen), child: _bandTiles(b)),
            KeyedSubtree(key: _slotKeys[b], child: _slot(context, b)),
          ],
        if (_wallOpen) _restOfWall(),
      ],
    );
  }

  /// The courses past the wall's five, two to a row; a tap opens that course's materials.
  Widget _restOfWall() {
    final rest = _courses.skip(_wallSize).toList();
    const gap = SizedBox(width: PlixSpace.s4, height: PlixSpace.s4);
    Widget tile(CourseClusterItem c) => CourseClusterCard(item: c, isTall: false, isSelected: false, onTap: () => _results(c.code));
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
      child: Column(
        children: [
          for (var i = 0; i < rest.length; i += 2) ...[
            if (i > 0) gap,
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tile(rest[i])),
                  gap,
                  Expanded(child: i + 1 < rest.length ? tile(rest[i + 1]) : const SizedBox.shrink()),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(CourseClusterItem c, {bool tall = false}) => KeyedSubtree(
        key: _tileKeys.putIfAbsent(c.code, GlobalKey.new),
        child: CourseClusterCard(
          item: c,
          isTall: tall,
          isSelected: _selectedCourseCode == c.code,
          onTap: () => _onToggleCourse(c.code),
        ),
      );

  Widget _bandTiles(int b) {
    final items = _bandItems(b);
    const gap = SizedBox(width: PlixSpace.s4, height: PlixSpace.s4);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: b == 0
            ? [
                Expanded(child: _tile(items.first, tall: true)),
                if (items.length > 1) ...[
                  gap,
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: _tile(items[1])),
                        if (items.length > 2) ...[gap, Expanded(child: _tile(items[2]))],
                      ],
                    ),
                  ),
                ],
              ]
            : [
                Expanded(child: _tile(items.first)),
                gap,
                Expanded(child: items.length > 1 ? _tile(items[1]) : const SizedBox.shrink()),
              ],
      ),
    );
  }

  Widget _slot(BuildContext context, int b) {
    final px = PlixTheme.of(context);
    final c = _openIn(b);
    return Unfold(
      id: c?.code,
      onSized: (h) => c == null ? null : _glideTo(b, c.code, h),
      child: c == null
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, PlixSpace.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(c.code, style: PlixType.titleLarge.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
                        ),
                      ),
                      Text(
                        CourseClusterCard.countLabel(c.resources.length),
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                      ),
                    ],
                  ),
                  const SizedBox(height: PlixSpace.s5),
                  if (c.resources.isEmpty)
                    Text('Nobody has shared this yet. Be the first.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted))
                  else
                    ..._typedList(c),
                ],
              ),
            ),
    );
  }

  /// A shelf of courses: each tile is one course code with how many notes it has, in the wall's small-tile style.
  /// Order follows [resources] (popular or newest); a tap opens that course's results.
  /// An opened course's materials, split by type: All · Past questions · Videos · Lecture notes · Study materials · Textbook,
  /// each with its count (past questions first: what students hunt for). Chips are the search filters' own.
  List<Widget> _typedList(CourseClusterItem c) {
    final counts = ResourceTypeCounts.of(c.resources); // videos are their own chip, never lecture notes
    final types = counts.keys.toList();
    final pick = _slotType[c.code] ?? 'All';
    final shown = pick == 'All' ? c.resources : c.resources.where((r) => r.formattedType == pick).toList();
    return [
      if (types.length > 1) ...[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final t in ['All', ...types]) ...[
                FilterChipFace(
                  label: t == 'All' ? 'All ${c.resources.length}' : '$t ${counts[t]}',
                  on: pick == t,
                  onTap: () => setState(() => _slotType[c.code] = t),
                ),
                const SizedBox(width: PlixSpace.s3),
              ],
            ],
          ),
        ),
        const SizedBox(height: PlixSpace.s5),
      ],
      // Videos: the course as a lecture series, "Up next" then numbered rows (09_Launch/picks/video-cards.html B)
      if (pick == 'Videos')
        VideoPlaylist(videos: shown, session: widget.session, onDetails: _onSelectMaterial)
      else
        for (final r in shown) PlixMaterialCard(resource: r, session: widget.session, onTap: () => _onSelectMaterial(r)),
    ];
  }

  Widget _courseShelf(BuildContext context, String title, List<PlixResource> resources, {bool byCount = false}) {
    if (resources.isEmpty) return const SizedBox.shrink();
    final groups = <String, List<PlixResource>>{};
    for (final r in resources) {
      final code = r.courseCode.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
      if (code.isEmpty) continue;
      groups.putIfAbsent(code, () => []).add(r);
    }
    if (groups.isEmpty) return const SizedBox.shrink();
    final known = {for (final c in _courses) c.code.trim().toUpperCase(): c.title};
    final items = [
      for (final e in (byCount
              ? (groups.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length)))
              : groups.entries.toList()) // newest first: insertion order follows published_at
          .take(6))
        CourseClusterItem(
          code: e.key,
          title: known[e.key] ?? {for (final r in e.value) r.formattedType}.join(' · '),
          resourcesCount: e.value.length,
          stickerAsset: PlixCatalogueCourse.stickerFor(e.key),
          resources: e.value,
        ),
    ];
    const gap = SizedBox(width: PlixSpace.s4, height: PlixSpace.s4);
    Widget tile(CourseClusterItem c) => CourseClusterCard(item: c, isTall: false, isSelected: false, onTap: () => _results(c.code));
    return Padding(
      padding: const EdgeInsets.only(top: PlixSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(context, title, _results),
          const SizedBox(height: PlixSpace.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i += 2) ...[
                  if (i > 0) gap,
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: tile(items[i])),
                        gap,
                        Expanded(child: i + 1 < items.length ? tile(items[i + 1]) : const SizedBox.shrink()),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shelf(BuildContext context, String title, List<PlixResource> resources, {String? empty}) {
    if (resources.isEmpty && empty == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: PlixSpace.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _head(context, title, _results),
          const SizedBox(height: PlixSpace.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (resources.isEmpty)
                  Text(empty!, style: PlixType.bodyMedium.copyWith(color: PlixTheme.of(context).inkMuted))
                else
                  for (final r in resources) PlixMaterialCard(resource: r, session: widget.session, onTap: () => _onSelectMaterial(r)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Their school and course are picked, but the catalogue doesn't have that course's list yet.
  Widget _comingSoonState(BuildContext context) => PlixState(
        art: 's31-no-results',
        // shorter, warmer (Mikky, 2026-12-01: "one line and shorter", "something cool")
        headline: 'Be the first in ${widget.session.chosenDepartment}.',
        body: 'Your notes will lead the shelf.',
        actions: [
          PlixQuietButton(icon: PlixIcons.scan, label: 'Scan', onTap: () => context.push(R.s20)),
          PlixQuietButton(icon: PlixIcons.fileImport, label: 'Import', onTap: () => context.push(R.s22)),
        ],
      );

  Widget _errorState(BuildContext context) => PlixState(
        headline: 'Explore didn’t load.',
        body: 'Check your connection, then try again.',
        actions: [PlixQuietButton(icon: PlixIcons.refresh, label: 'Retry', onTap: _loadLiveCatalogue)],
      );
}
