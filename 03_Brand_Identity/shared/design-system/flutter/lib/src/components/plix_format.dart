// Hand-written (v0.2.0 craft pass). Counts, plurals and the badge cap, so no widget prints "1 students",
// "+1 pages" or "99999". Every number these return is shown with PlixType.tabular.
import '../generated/plix_components.g.dart';

abstract final class PlixFormat {
  /// 99999 -> "99,999". English digit grouping. Swap for intl's NumberFormat when the app localises.
  static String count(int n) {
    final String s = n.abs().toString();
    final StringBuffer b = StringBuffer(n < 0 ? '-' : '');
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// "student" for exactly 1, "students" for everything else (0 included), per English plural rules.
  static String plural(int n, String one, String other) => n == 1 ? one : other;

  /// "1 student", "0 students", "99,999 students".
  static String countNoun(int n, String one, String other) => '${count(n)} ${plural(n, one, other)}';

  /// Nav and row badges: "7", "99+" (component.badge.max).
  static String badge(int n) => n > PlixC.badgeMax ? '${PlixC.badgeMax}+' : count(n);
}
