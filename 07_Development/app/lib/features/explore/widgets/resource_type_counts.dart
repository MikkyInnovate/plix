import '../../../data/models/models.dart';

/// How an opened course's (or a search's) materials split by type, for the type chips.
/// Videos are their own type, second after past questions so they're seen; they never count as lecture notes, whatever
/// the row's `type` says (Mikky, 2026-12-01: "Where are the videos? I can't see them.").
abstract final class ResourceTypeCounts {
  static const List<String> order = ['Past questions', 'Videos', 'Lecture notes', 'Study materials', 'Textbook'];

  /// Type → count, in [order], then any other type in the order first met. Empty types are left out.
  static Map<String, int> of(Iterable<PlixResource> resources) {
    final counts = <String, int>{};
    for (final r in resources) {
      counts[r.formattedType] = (counts[r.formattedType] ?? 0) + 1;
    }
    return {
      for (final t in order)
        if (counts.containsKey(t)) t: counts[t]!,
      for (final e in counts.entries)
        if (!order.contains(e.key)) e.key: e.value,
    };
  }

  /// The chip labels, "All 55" first: "All 55", "Past questions 6", "Videos 21", "Lecture notes 27", "Textbook 1".
  static List<String> labels(List<PlixResource> resources) => [
        'All ${resources.length}',
        for (final e in of(resources).entries) '${e.key} ${e.value}',
      ];
}
