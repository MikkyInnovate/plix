import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every crest the list names is in the bundle, and the catalogue's own names reach the ones we have.
void main() {
  test('crests exist and match catalogue names', () {
    final src = File('lib/features/onboarding/s04_university_screen.dart').readAsStringSync();
    final map = {
      for (final m in RegExp(r"^    '((?:[^'\\]|\\.)+)': '([a-z]+)',", multiLine: true).allMatches(src)) m[1]!: m[2]!,
    };
    for (final k in map.values) {
      expect(File('assets/images/crests/$k.png').existsSync(), isTrue, reason: k);
    }
    final names = (jsonDecode(File('assets/data/catalogue_institutions.json').readAsStringSync()) as List).map((r) => r['name']).toSet();
    expect(map.keys.where(names.contains).length, greaterThanOrEqualTo(38));
    expect(names, containsAll(['Obafemi Awolowo University', 'Nnamdi Azikiwe University, Awka']));
  });
}
