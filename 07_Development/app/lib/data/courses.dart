import 'courses.g.dart';

/// A programme a student can pick on S02.
class PlixCourse {
  PlixCourse(this.title, this.art, this.weight, this.aliases) : folded = PlixCourses.fold(title);

  final String title;

  /// Sticker file under illustrations/subjects.
  final String art;

  /// How many universities offer it, roughly: breaks ties in search.
  final int weight;
  final List<String> aliases;
  final String folded;
  late final List<String> words = folded.split(' ');
}

/// S02's search (S02-studying/index.html): case, accents and punctuation ignored; exact title or short form first, then
/// every word starting with what's typed, then a short form's words, then mid-word.
abstract final class PlixCourses {
  static final List<PlixCourse> all = [
    for (final line in plixCoursesData.trim().split('\n'))
      () {
        final p = line.split('|');
        return PlixCourse(p[0], p[1], int.parse(p[2]), [for (final a in p[3].split(',')) if (a.isNotEmpty) a]);
      }(),
  ];

  static const popular = [
    'Computer Science', 'Medicine and Surgery', 'Law', 'Economics', 'Accounting', //
    'Nursing', 'Pharmacy', 'Biochemistry', 'Mass Communication', 'Mechanical Engineering',
  ];

  /// A course the student added uses the plain book.
  static const plainArt = 'philosophy';

  static final Map<String, String> _art = {for (final c in all) c.title: c.art};
  static String artOf(String title) => _art[title] ?? plainArt;

  static const _marks = {'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ẹ': 'e', 'í': 'i', 'ì': 'i', 'ó': 'o', 'ò': 'o', 'ọ': 'o', 'ö': 'o', 'ú': 'u', 'ù': 'u', 'ü': 'u', 'ṣ': 's', 'ñ': 'n', 'ç': 'c'};
  static const _stop = {'and', 'of', 'in', 'with', 'the', 'for', 'or'};

  static String fold(String s) => s
      .toLowerCase()
      .split('')
      .map((c) => _marks[c] ?? c)
      .join()
      .replaceAll('&', ' and ')
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();

  static List<String> search(String q, {List<String> own = const []}) {
    final f = fold(q);
    if (f.isEmpty) return const [];
    final toks = f.split(' ').where((t) => !_stop.contains(t)).toList();
    bool starts(List<String> list) => toks.isNotEmpty && toks.every((t) => list.any((w) => w.startsWith(t)));
    int tier(PlixCourse c) {
      if (c.folded == f || c.aliases.contains(f)) return 0;
      if (starts(c.words)) return 1;
      if (c.aliases.any((a) => starts(a.split(' ')))) return 2;
      return c.folded.contains(f) ? 3 : -1;
    }

    final hits = [
      for (final c in all)
        if (tier(c) case final t when t >= 0) (t, c),
    ]..sort((a, b) {
        if (a.$1 != b.$1) return a.$1 - b.$1;
        if (a.$2.weight != b.$2.weight) return b.$2.weight - a.$2.weight;
        if (a.$2.title.length != b.$2.title.length) return a.$2.title.length - b.$2.title.length;
        return a.$2.title.compareTo(b.$2.title);
      });
    return [
      for (final o in own)
        if (!_art.containsKey(o) && fold(o).contains(f)) o,
      for (final h in hits) h.$2.title,
    ];
  }
}
