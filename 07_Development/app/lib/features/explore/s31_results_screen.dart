import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_state.dart';
import '../video/focus_player_screen.dart';
import '../video/youtube_link.dart';
import 'widgets/plix_material_card.dart';
import 'widgets/resource_type_counts.dart';
import 'widgets/video_playlist.dart';
import 'widgets/results_filter_bar.dart';

/// S31 · Results. Filters open in place (Mikky n084 C, [ResultsFilterBar]): choosing a chip turns the row into that
/// filter's options and pushes the results down; a set chip is near-black and shows its value. Level is dropped once the
/// student has answered it (n054); their own school's notes come first, other schools' follow. University is left out:
/// this query has only institution ids, no names to list or match.
class S31ResultsScreen extends StatefulWidget {
  const S31ResultsScreen({super.key, required this.session, this.initialQuery = ''});

  final AppSession session;
  final String initialQuery;

  @override
  State<S31ResultsScreen> createState() => _S31ResultsScreenState();
}

class _S31ResultsScreenState extends State<S31ResultsScreen> {
  late final TextEditingController _search = TextEditingController(text: widget.initialQuery);
  final Map<String, String> _value = {};
  String? _open;
  Timer? _debounce;
  int _run = 0;

  List<PlixResource> _all = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  String get _query => _search.text.trim();

  void _typed(String _) {
    _debounce?.cancel();
    _debounce = Timer(PlixDurations.medium, _load);
  }

  /// A YouTube link opens the focus player instead of searching for it.
  void _submit(String query) {
    final link = YoutubeLink.parse(query);
    if (link == null) {
      _load();
      return;
    }
    _debounce?.cancel();
    context.push(FocusPlayerScreen.location(link));
  }

  Future<void> _load() async {
    final run = ++_run;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      var query = SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, level, page_count, size_bytes, thumb_path, published_at, institution_id, pdf_path')
          .eq('status', 'live')
          .eq('permission', 'granted');
      // Characters PostgREST reads as syntax don't belong in a course code or a topic.
      final q = _query.replaceAll(RegExp('[,()%*"\\\\]'), ' ').trim();
      if (q.isNotEmpty) {
        final compact = q.replaceAll(' ', '');
        query = query.or('title.ilike.%$q%,course_code_display.ilike.%$q%,course_code_norm.ilike.%$compact%');
      }
      final res = await query.limit(60);
      if (!mounted || run != _run) return;
      setState(() {
        _loading = false;
        _all = [
          for (final row in res as List)
            () {
              final r = row as Map<String, dynamic>;
              final mine = r['institution_id'] == widget.session.chosenInstitutionId;
              return PlixResource(
                id: r['id'] as String? ?? '',
                title: r['title'] as String? ?? 'Study Document',
                type: r['type'] as String? ?? 'lecture_notes',
                university: mine ? widget.session.chosenUniversity : '',
                mb: double.parse(((r['size_bytes'] as int? ?? 1048576) / (1024 * 1024)).toStringAsFixed(2)),
                pages: r['page_count'] as int? ?? 1,
                by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
                courseCode: r['course_code_display'] as String? ?? '',
                level: r['level'] as String? ?? '',
                status: 'live',
                filePath: r['pdf_path'] as String? ?? '',
              );
            }(),
        ];
      });
    } catch (_) {
      if (mounted && run == _run) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  // a-pile.html's row, in its order: Type, Course, University, Level, Year. University can't be matched here (see above).
  List<ResultsFilter> get _filters => [
        // Videos only when the results have some (they're never lecture notes, see ResourceTypeCounts).
        ResultsFilter(
          id: 'type',
          name: 'Type',
          any: 'Any type',
          options: [
            for (final t in ResourceTypeCounts.order)
              if (t != 'Videos' || _all.any((r) => r.isVideo) || _value['type'] == 'Videos') t,
          ],
        ),
        ResultsFilter(id: 'course', name: 'Course', any: 'Any course', options: {for (final r in _all) if (r.courseCode.isNotEmpty) r.courseCode}.toList()..sort()),
        if (widget.session.chosenLevel.isEmpty)
          const ResultsFilter(id: 'level', name: 'Level', any: 'Any level', options: ['100 level', '200 level', '300 level', '400 level', '500 level']),
        ResultsFilter(id: 'year', name: 'Year', any: 'Any year', options: [for (var y = DateTime.now().year, i = 0; i < 5; i++) '${y - i}']),
      ];

  /// 300 level, Part 3 and a bare "300" are the same year (a-pile.html `year()`).
  static String _yearOf(String level) {
    final m = RegExp(r'^\s*([1-9])00\b|^\s*part\s*([1-9])\b', caseSensitive: false).firstMatch(level);
    return m == null ? level.trim().toLowerCase() : (m.group(1) ?? m.group(2)!);
  }

  static bool _inYear(String title, String year) {
    final y = int.parse(year);
    final m = RegExp(r'\b((?:19|20)\d\d)\s*(?:–|-|to)\s*((?:19|20)\d\d)\b').firstMatch(title);
    if (m != null) return int.parse(m.group(1)!) <= y && y <= int.parse(m.group(2)!);
    return RegExp('\\b$year\\b').hasMatch(title);
  }

  List<PlixResource> get _hits => [
        for (final r in _all)
          if ((_value['type'] == null || r.formattedType == _value['type']) &&
              (_value['course'] == null || r.courseCode == _value['course']) &&
              (_value['level'] == null || (r.level.isNotEmpty && _yearOf(r.level) == _yearOf(_value['level']!))) &&
              (_value['year'] == null || _inYear(r.title, _value['year']!)))
            r,
      ];

  void _choose(String id, String? value) => setState(() {
        value == null ? _value.remove(id) : _value[id] = value;
        _open = null;
      });

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return PopScope(
      // Back closes an open filter first.
      canPop: _open == null,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => _open = null);
      },
      child: Scaffold(
        backgroundColor: px.background,
        appBar: AppBar(
          toolbarHeight: PlixC.appBarHeight,
          leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: PlixSpace.s5),
            child: PlixSearchField(
              hint: 'Course code or topic',
              controller: _search,
              autofocus: widget.initialQuery.isEmpty,
              onChanged: _typed,
              onSubmitted: _submit,
            ),
          ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _open == null ? null : () => setState(() => _open = null),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: PlixNavDock.listBottomPad(context)),
            children: [
              ResultsFilterBar(
                filters: _filters,
                values: _value,
                open: _open,
                enabled: !_failed,
                onOpen: (id) => setState(() => _open = id),
                onChoose: _choose,
              ),
              // While a filter is open a tap on the results only closes it: it doesn't open a card (a-pile.html).
              for (final w in _body(context)) _open == null ? w : AbsorbPointer(child: w),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    final px = PlixTheme.of(context);
    Widget line(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixSpace.s4),
          child: Text(t, style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
        );
    if (_loading) {
      return [
        Semantics(
          label: 'Loading results',
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, 0),
            child: Column(
              children: [
                for (var i = 0; i < 4; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: PlixSpace.s4),
                    child: PlixSkeleton(height: PlixSpace.s14 + PlixSpace.s9, radius: PlixRadius.card),
                  ),
              ],
            ),
          ),
        ),
      ];
    }
    if (_failed) {
      return [
        PlixState(
          headline: 'Search didn’t load.',
          body: 'Check your connection, then try again.',
          actions: [PlixQuietButton(icon: PlixIcons.refresh, label: 'Retry', onTap: _load)],
        ),
      ];
    }
    final hits = _hits;
    if (hits.isEmpty) {
      return [
        PlixState(
          art: 's31-no-results',
          headline: 'Nobody has shared this yet. Be the first.',
          actions: [
            PlixQuietButton(icon: PlixIcons.scan, label: 'Scan', onTap: () => context.push(R.s20)),
            PlixQuietButton(icon: PlixIcons.fileImport, label: 'Import', onTap: () => context.push(R.s22)),
          ],
        ),
      ];
    }
    final mine = hits.where((r) => r.university.isNotEmpty).toList();
    final others = hits.where((r) => r.university.isEmpty).toList();
    Widget card(PlixResource r) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
          child: PlixMaterialCard(resource: r, session: widget.session, onTap: () => context.push('/explore/r/${r.id}')),
        );
    // Filtered to Videos: one playlist, this school's first ("Up next", then numbered rows; video-cards.html B).
    if (_value['type'] == 'Videos') {
      return [
        line(PlixFormat.countNoun(hits.length, 'result', 'results')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
          child: VideoPlaylist(videos: [...mine, ...others], session: widget.session, onDetails: (r) => context.push('/explore/r/${r.id}')),
        ),
      ];
    }
    return [
      line(PlixFormat.countNoun(hits.length, 'result', 'results')),
      for (final r in mine) card(r),
      if (others.isNotEmpty) ...[
        if (widget.session.chosenUniversity.isNotEmpty) line('From other schools'),
        for (final r in others) card(r),
      ],
    ];
  }
}
