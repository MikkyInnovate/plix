import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/onboarding/uni_monogram.dart';

/// The S04 fallback badge: initials from the words that tell schools apart, and a tint that never changes for a name.
void main() {
  test('initials skip the words every name shares', () {
    expect(uniInitials('Abdullahi Fodio University of Science and Technology, Aliero'), 'AF');
    expect(uniInitials('Abia State University, Uturu'), 'AB');
    expect(uniInitials('Abiola Ajimobi Technical University (Tech-U)'), 'AA');
    expect(uniInitials('Achievers University, Owo'), 'AC');
    expect(uniInitials('Adamawa State University Mubi'), 'AD');
    expect(uniInitials('Federal University of Technology Akure'), 'AK');
    expect(uniInitials('Federal University Dutse'), 'DU');
    expect(uniInitials('Federal University of Technology, Owerri'), 'OW');
    expect(uniInitials('Gombe State University (GSU)'), 'GSU');
    expect(uniInitials('Chukwuemeka Odumegwu Ojukwu University'), 'COO');
    expect(uniInitials('University of Maiduguri'), 'MA');
    expect(uniInitials('Obafemi Awolowo University', short: 'OAU'), 'OAU');
    expect(uniInitials('Babcock University', short: 'Babcock'), 'BA');
  });

  test('every catalogue school gets 2–4 letters and a stable tint', () {
    final names = (jsonDecode(File('assets/data/catalogue_institutions.json').readAsStringSync()) as List).map((r) => r['name'] as String);
    for (final n in names) {
      final i = uniInitials(n);
      expect(i.length, inInclusiveRange(2, 4), reason: n);
      expect(RegExp(r'^[A-ZÀ-Þ]+$').hasMatch(i), isTrue, reason: '$n → $i');
      expect(uniTint(n).id, uniTint(n).id);
    }
    expect(uniTint('Abia State University, Uturu').id, isNot(uniTint('Achievers University, Owo').id));
  });
}
