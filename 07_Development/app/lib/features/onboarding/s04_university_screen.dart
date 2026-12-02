import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/catalogue_service.dart';
import '../../core/session.dart';
import '../../data/courses.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/spread_tile.dart';
import 'onboarding_frame.dart';
import 'uni_monogram.dart';
import 's04_magnifier_rail.dart';

/// S04 · Which university? C · Search first (Mikky 2026-11-08): the whole list under a pinned search that narrows as you
/// type (short names and cities match); a pick stays selected in place; the A–Z rail (n012 B, Magnifier) scrubs the list and
/// leaves while results show. Nothing matches: keep what was typed.
class S04UniversityScreen extends StatefulWidget {
  const S04UniversityScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S04UniversityScreen> createState() => _S04UniversityScreenState();
}

/// One university as the list sorts and draws it: "University of Lagos" sits under L.
class _Uni {
  _Uni(this.u)
      : key = u.name.replaceFirst(RegExp('^University of (the )?'), '').replaceFirst('Université ', ''),
        hay = PlixCourses.fold([u.name, u.short, u.city, u.country, ...u.aliases].join(' '));

  final PlixUniversity u;
  final String key;
  final String hay;

  late final String letter = PlixCourses.fold(key).isEmpty ? '#' : PlixCourses.fold(key)[0].toUpperCase();
  late final String name = PlixCourses.fold(u.name);
  late final String short = PlixCourses.fold(u.short).replaceAll(' ', '');
  late final String meta = [
    if (u.short.isNotEmpty) u.short,
    // every school is Nigerian, so the country adds nothing; a real city does (Mikky, 2026-11-30)
    [if (u.city.isNotEmpty) u.city, if (u.country.isNotEmpty && !{'NG', 'NGA', 'NIGERIA'}.contains(u.country.toUpperCase())) u.country].join(', '),
  ].where((s) => s.isNotEmpty).join(' · ');


  /// 0 exact short name, 1 a start, 2 inside the name, 3 city or country, 4 every word somewhere, -1 no.
  int score(String q) {
    final qc = q.replaceAll(' ', '');
    if (short == qc) return 0;
    if (name.startsWith(q) || name.contains(' $q') || (qc.length >= 2 && short.startsWith(qc))) return 1;
    if (u.aliases.any((a) => qc.length >= 2 && PlixCourses.fold(a).replaceAll(' ', '').startsWith(qc))) return 1;
    if (name.contains(q)) return 2;
    if (q.length >= 2 && PlixCourses.fold('${u.city} ${u.country}').contains(q)) return 3;
    final toks = q.split(' ');
    return toks.length > 1 && toks.every(hay.contains) ? 4 : -1;
  }
}

class _S04UniversityScreenState extends State<S04UniversityScreen> {
  static const double _gutter = PlixSpace.s9;

  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();

  List<_Uni> _all = [];
  PlixUniversity? _picked;

  /// Kept as they typed it, when the list doesn't have it.
  String? _custom;

  List<double> _heights = [];
  double _measuredFor = 0;

  static const Map<String, String> _crestMap = {
    'Addis Ababa University': 'aau',
    'Ahmadu Bello University, Zaria': 'abu',
    'Ain Shams University': 'asu',
    'Ashesi University': 'ashesi',
    'Babcock University': 'babcock',
    'Cairo University': 'cairo',
    'University of Cape Coast': 'ucc',
    'University of Cape Town': 'uct',
    'University of Dar es Salaam': 'udsm',
    'University of Delhi': 'du',
    'University of Ghana': 'ug',
    'University of Ibadan': 'ui',
    'University of Ilorin': 'unilorin',
    'University of Lagos': 'unilag',
    'University of Nairobi': 'uon',
    'University of Nigeria, Nsukka': 'unn',
    'Nnamdi Azikiwe University': 'unizik',
    'Nnamdi Azikiwe University, Awka': 'unizik', // the catalogue's name
    'Obafemi Awolowo University': 'oau', // the catalogue's name
    'Obafemi Awolowo University, Ile-Ife': 'oau',
    'Peking University': 'pku',
    'University of Port Harcourt': 'uniport',
    'University of Pretoria': 'up',
    'University of Rwanda': 'ur',
    'Stellenbosch University': 'su',
    'Strathmore University': 'strathmore',
    'University of Toronto': 'uoft',
    'University of the Witwatersrand, Johannesburg': 'wits',
    'University of Zambia': 'unza',
    'Kenyatta University': 'ku',
    'Kwame Nkrumah University of Science and Technology': 'knust',
    'Lagos State University': 'lasu',
    'Lagos Business School': 'lbs',
    'Makerere University': 'mak',
    // Added 2026-11-30 (crests/SOURCES.md): permission still needed before launch.
    'Abdulkadir Kure University': 'akure',
    'Abubakar Tafawa Balewa University, Bauchi': 'atbu',
    'Adeleke University, Ede': 'adeleke',
    'Baze University': 'baze',
    'Benson Idahosa University': 'biu',
    'Bingham University': 'bingham',
    'Federal University of Agriculture, Abeokuta': 'fuagric',
    'Federal University of Lafia': 'fulafia',
    'Federal University of Technology, Owerri': 'futo',
    'Fountain University, Osogbo': 'fountain',
    'Godfrey Okoye University': 'gouni',
    'McPherson University': 'mcpherson',
    'Michael Okpara University of Agriculture, Umudike': 'mouau',
    'National Open University of Nigeria (NOUN)': 'noun',
    'Renaissance University, Enugu': 'renaissance',
    'University of Jos (UNIJOS)': 'unijos',
    // Added 2026-12-01 (crests/SOURCES.md): catalogue names, Wikipedia/Commons files; permission still needed before launch.
    'Abia State University, Uturu': 'absu',
    'African Aviation and Aerospace University, Abuja': 'aaau',
    'Augustine University': 'augustine',
    'Bayero University Kano': 'buk',
    'Clifford University': 'clifford',
    'Covenant University': 'covenant',
    'Evangel University Akaeze': 'evangel',
    'Federal University of Agriculture, Zuru': 'fuazuru',
    'Miva Open University Abuja': 'miva',
    'Nigerian Defence Academy Kaduna': 'nda',
    'PeaceLand University, Enugu State': 'peaceland',
    'University of Osun State (Osun State University), Osogbo (UNIOSUN)': 'uniosun',
  };

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) widget.session.setOnboardingStep('S04');
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _use(List<PlixUniversity> unis) {
    if (!mounted) return;
    setState(() {
      _all = [for (final u in unis) _Uni(u)]..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
      _measuredFor = 0;
      final s = widget.session;
      // Coming back to it from Me shows the answer; a first answer starts empty.
      if (widget.isEdit) {
        for (final x in _all) {
          if (x.u.name == s.chosenUniversity || x.u.short == s.chosenUniversity) _picked = x.u;
        }
      }
    });
  }

  Future<void> _load() async {
    final live = await CatalogueService.instance.getInstitutions();
    if (live.isNotEmpty) return _use(live);
    try {
      final list = jsonDecode(await rootBundle.loadString('assets/data/universities.json')) as List<dynamic>;
      _use([
        for (final item in list)
          PlixUniversity(
            name: item['name'] as String,
            short: item['short'] as String? ?? '',
            city: item['city'] as String? ?? '',
            country: item['country'] as String? ?? '',
            aliases: (item['aliases'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
          ),
      ]);
    } catch (_) {}
  }

  String get _query => _search.text.trim();

  List<_Uni> get _results {
    final q = PlixCourses.fold(_query);
    if (q.isEmpty) return _all;
    final hits = [
      for (final u in _all)
        if (u.score(q) case final s when s >= 0) (s, u),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2.key.compareTo(b.$2.key));
    return [for (final h in hits) h.$2];
  }

  // ---------- the rail ----------
  double _offsetOf(int index) => _heights.take(index).fold(0, (a, b) => a + b);

  /// The letters that exist, keyed on the name without "University of", each with its first row.
  List<RailSection> get _sections {
    final out = <RailSection>[];
    for (var i = 0; i < _all.length; i++) {
      if (i == 0 || _all[i].letter != _all[i - 1].letter) {
        out.add(RailSection(_all[i].letter, i, 1));
      } else {
        final l = out.removeLast();
        out.add(RailSection(l.letter, l.first, l.count + 1));
      }
    }
    return out;
  }

  void _pick(PlixUniversity u) {
    FocusScope.of(context).unfocus();
    setState(() {
      _picked = u;
      _custom = null;
    });
  }

  void _save() {
    final p = _picked;
    if (p != null) {
      widget.session.setChosenUniversity(p.name, institutionId: p.id.isNotEmpty ? p.id : null);
    } else if (_custom != null) {
      widget.session.setChosenUniversity(_custom!);
    }
    widget.isEdit ? context.pop() : context.push(R.s08);
  }

  /// Row heights from the real text, so the rail lands exactly on a letter.
  void _measure(BuildContext context, double width, List<_Uni> rows) {
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    final double textW = width - PlixSpace.insetScreen - _gutter - PlixSpace.s5 * 4 - PlixC.listRowLeadingSize - PlixIcon.lg;
    double h(String t, TextStyle s) {
      final p = TextPainter(text: TextSpan(text: t, style: base.merge(s)), textDirection: TextDirection.ltr, textScaler: scaler)..layout(maxWidth: textW);
      final v = p.height;
      p.dispose();
      return v;
    }

    _heights = [
      for (final r in rows)
        (h(r.u.name, PlixType.titleMedium) + (r.meta.isEmpty ? 0 : h(r.meta, PlixType.bodySmall)) + PlixSpace.s1 + PlixSpace.s4 * 2)
                .ceilToDouble()
                .clamp(PlixSpace.s13, double.infinity) +
            PlixSpace.s1,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final rows = _results;
    final searching = _query.isNotEmpty;
    return OnboardingFrame(
      title: 'Which university?',
      lede: 'Used to rank results, never to hide any. You can change this any time in Me.',
      isEdit: widget.isEdit,
      backTo: R.s03,
      scrolls: false,
      onSkip: () => context.push(R.s08),
      onContinue: _picked == null && _custom == null ? null : _save,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: PlixSpace.s5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s4),
              child: PlixSearchField(
                hint: 'Search universities',
                controller: _search,
                onChanged: (_) {
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                  setState(() => _measuredFor = 0);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen + PlixSpace.s2, 0, PlixSpace.insetScreen, PlixSpace.s4),
              child: Text(
                !searching
                    ? 'Try UNILAG or a city'
                    : rows.isEmpty
                        ? 'No university matches “$_query” yet.'
                        : PlixFormat.countNoun(rows.length, 'result', 'results'),
                style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                if (_measuredFor != box.maxWidth || _heights.length != rows.length) {
                  _measure(context, box.maxWidth, rows);
                  _measuredFor = box.maxWidth;
                }
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (rows.isEmpty && searching)
                      Padding(
                        padding: const EdgeInsets.only(left: PlixSpace.insetScreen, right: _gutter),
                        child: Align(alignment: Alignment.topCenter, child: _customRow(context)),
                      )
                    else
                      ListView.builder(
                        controller: _scroll,
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.only(left: PlixSpace.insetScreen, right: _gutter, bottom: PlixSpace.s8),
                        itemCount: rows.length,
                        itemExtentBuilder: (i, _) => i < _heights.length ? _heights[i] : null,
                        itemBuilder: (context, i) => Padding(
                          padding: const EdgeInsets.only(bottom: PlixSpace.s1),
                          child: _row(context, rows[i]),
                        ),
                      ),
                    Positioned.fill(
                      child: S04MagnifierRail(
                        sections: _sections,
                        controller: _scroll,
                        offsetOf: _offsetOf,
                        hidden: searching,
                        onScrubStart: () => FocusScope.of(context).unfocus(), // a scrub puts the keyboard away
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ],
    );
  }

  static Rect _art(Size s) =>
      Rect.fromLTWH(PlixSpace.s5, (s.height - PlixC.listRowLeadingSize) / 2, PlixC.listRowLeadingSize, PlixC.listRowLeadingSize);

  Widget _row(BuildContext context, _Uni r) {
    final px = PlixTheme.of(context);
    final on = _picked?.name == r.u.name;
    final crest = _crestMap[r.u.name];
    return SpreadTile(
      key: ValueKey(r.u.name),
      selected: on,
      color: px.background,
      onTap: () => _pick(r.u),
      semanticLabel: '${r.u.name}, ${r.meta}',
      artRect: _art,
      art: crest == null
          ? UniMonogram(name: r.u.name, short: r.u.short)
          : Container(
              padding: const EdgeInsets.all(PlixSpace.s2),
              decoration: BoxDecoration(color: PlixPalette.grey0, borderRadius: BorderRadius.circular(PlixRadius.chip)),
              child: Image.asset('assets/images/crests/$crest.png', fit: BoxFit.contain, errorBuilder: (_, __, ___) => UniMonogram(name: r.u.name, short: r.u.short)),
            ),
      builder: (context, ink, muted) => _words(r.u.name, r.meta, ink, muted, on),
    );
  }

  Widget _words(String title, String meta, Color ink, Color muted, bool on) => Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.s5 * 2 + PlixC.listRowLeadingSize, PlixSpace.s4, PlixSpace.s5, PlixSpace.s4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: PlixType.titleMedium.copyWith(color: ink)),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: PlixSpace.s1),
                    Text(meta, style: PlixType.bodySmall.copyWith(color: muted)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: PlixSpace.s5),
            SizedBox(width: PlixIcon.lg, child: TileCheck(on: on)),
          ],
        ),
      );

  Widget _customRow(BuildContext context) {
    final px = PlixTheme.of(context);
    final q = _query;
    final on = _custom == q;
    return SpreadTile(
      selected: on,
      color: px.background,
      onTap: () {
        FocusScope.of(context).unfocus();
        setState(() {
          _custom = q;
          _picked = null;
        });
      },
      semanticLabel: 'Not listed? Use $q',
      artRect: _art,
      art: const UniMonogram.plus(),
      builder: (context, ink, muted) => _words(
        on ? q : 'Not listed? Use “$q”',
        on ? 'Not listed yet · kept as you typed it' : 'Kept as you typed it. We add it to the list.',
        ink,
        muted,
        on,
      ),
    );
  }
}
