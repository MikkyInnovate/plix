// Hand-written. Small shared helpers for the widgets (a Phosphor glyph, 05b art).
// Not exported from the package: widgets import it relatively.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../generated/plix_tokens.g.dart';

/// A Phosphor glyph (v0.2.2, icons.md §4). [icon] is a `PlixIcons.*` value: Regular at rest, `<key>Fill` when active or selected.
/// Decorative by default: put the meaning on the button / row (tooltip or Semantics label).
Widget plixGlyph(IconData icon, Color color, {double size = PlixIcon.lg}) =>
    ExcludeSemantics(child: Icon(icon, color: color, size: size));

/// A 05b illustration, untouched: `illustration/<id>.svg`, or `<id>-dark.svg` in dark mode.
/// The app bundles 05b_Illustration/svg/ under `illustration/` (see flutter/README.md). Always decorative.
Widget plixArt(BuildContext context, String id, {required double size}) {
  final bool dark = Theme.of(context).brightness == Brightness.dark;
  final String file = dark ? 'illustration/$id-dark.svg' : 'illustration/$id.svg';
  return ExcludeSemantics(child: SvgPicture.asset(file, width: size, height: size));
}

/// "butter" -> "Butter" (TalkBack labels for Tag colours).
String plixColourName(String id) => id.isEmpty ? id : '${id[0].toUpperCase()}${id.substring(1)}';
