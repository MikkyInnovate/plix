import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The badge a university without a crest gets: a filled tile in a soft Tag tint picked from its name, with its initials.
/// Same 40 dp tile and chip radius as a crest, so a list of crests and badges reads as one set (Mikky, 2026-12-01:
/// "Some uni logos are off" — the old outlined box looked like a missing image).

/// Words that never give a letter: they are on almost every name, so they don't tell schools apart.
const _stop = {'university', 'of', 'the', 'and', 'for', 'in', 'at', 'on', 'state', 'federal', '&', 'rev', 'fr'};

/// Field words, used only when nothing else is left ("Federal University of Technology Akure" → AK, not TA).
const _field = {
  'technology', 'technical', 'agriculture', 'agricultural', 'science', 'sciences', 'education', 'health', 'medical',
  'environmental', 'management', 'arts', 'polytechnic', 'college',
};

/// 2–3 letter initials for a university name.
///
/// 1. A real short name of 2–4 capitals wins (OAU; KNUST is too long so it falls through), then a bracketed one ("(GSU)").
/// 2. Otherwise read the name before any comma or bracket, skip [_stop] words, and prefer the words before "University"
///    (the founder or place that names it); with none there, use the words after it. Field words ([_field]) drop out
///    whenever a name word is left; with only field words, the town after the comma names it ("…Technology, Owerri" → OW).
/// 3. Three or more words give three letters, two give two, one word gives its first two letters ("Abia State University" → AB).
String uniInitials(String name, {String short = ''}) {
  final sc = short.replaceAll(RegExp(r'[^A-Za-z]'), '');
  if (sc.length >= 2 && sc.length <= 4 && sc == sc.toUpperCase()) return sc;
  // the name's own acronym in brackets: "Gombe State University (GSU)"
  final own = RegExp(r'\(([A-Z]{2,4})\)').firstMatch(name);
  if (own != null) return own[1]!;

  final base = name.split(',').first.replaceAll(RegExp(r'\(.*?\)|\(.*$'), ' ');
  final words = [
    for (final w in base.split(RegExp(r'[\s\-–/]+')))
      if (w.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '') case final c when c.isNotEmpty) c,
  ];
  final at = words.indexWhere((w) => w.toLowerCase() == 'university');
  bool sig(String w) => !_stop.contains(w.toLowerCase());
  bool named(String w) => !_field.contains(w.toLowerCase());
  final before = at > 0 ? words.sublist(0, at).where(sig).toList() : <String>[];
  final after = (at >= 0 ? words.sublist(at + 1) : words).where(sig).toList();
  final beforePlace = before.where(named).toList();
  final afterPlace = after.where(named).toList();
  // "Federal University of Technology, Owerri": only field words before the comma, so the town after it names the school
  final town = [
    if (name.contains(','))
      for (final w in name.split(',')[1].trim().split(RegExp(r'[\s\-–/]+')))
        if (w.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '') case final c when c.isNotEmpty && sig(c)) c,
  ].take(1).toList();
  final pick = beforePlace.isNotEmpty
      ? beforePlace
      : before.isNotEmpty
          ? before
          : afterPlace.isNotEmpty
              ? afterPlace
              : town.isNotEmpty
                  ? town
                  : after.isNotEmpty
                      ? after
                      : words;
  if (pick.isEmpty) return '?';
  if (pick.length == 1) {
    final w = pick.first;
    return (w.length > 1 ? w.substring(0, 2) : w).toUpperCase();
  }
  return pick.take(3).map((w) => w[0]).join().toUpperCase();
}

/// The light half of the Tag palette: the dark three (teal, night, cocoa) turn muddy as a tint.
const _tints = [
  PlixTagColors.butter, PlixTagColors.apricot, PlixTagColors.coral, PlixTagColors.aqua,
  PlixTagColors.sky, PlixTagColors.iris, PlixTagColors.sand,
];

/// The same Tag colour for a name on every device and every run (FNV-1a; `String.hashCode` isn't guaranteed stable).
PlixTagColor uniTint(String name) {
  var h = 0x811c9dc5;
  for (final c in name.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return _tints[h % _tints.length];
}

/// The badge itself. [text] null draws a plus in the same tile (the "Not listed? Use …" row), outlined, since it's an action.
class UniMonogram extends StatelessWidget {
  const UniMonogram({super.key, required this.name, this.short = ''}) : plus = false;
  const UniMonogram.plus({super.key})
      : name = '',
        short = '',
        plus = true;

  final String name;
  final String short;
  final bool plus;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    if (plus) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: px.background,
          borderRadius: BorderRadius.circular(PlixRadius.chip),
          border: Border.all(color: px.lineStrong),
        ),
        child: Icon(PhosphorIconsRegular.plus, size: PlixIcon.md, color: px.inkMuted),
      );
    }
    final tag = uniTint(name);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // a soft wash of the Tag colour over the page: stronger on dark so it still reads as a colour
    final fill = Color.alphaBlend(tag.bg.withValues(alpha: dark ? 0.30 : 0.38), px.background);
    final letters = uniInitials(name, short: short);
    return ExcludeSemantics(
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(PlixRadius.chip)),
        child: FittedBox(
          fit: BoxFit.scaleDown, // a 4-letter short name or a large text scale shrinks; it never clips
          child: Text(
            letters,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.noScaling, // the tile is a fixed 40 dp image, like the crests beside it
            style: (letters.length > 2 ? PlixType.labelLarge : PlixType.titleSmall)
                .copyWith(color: px.ink, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
