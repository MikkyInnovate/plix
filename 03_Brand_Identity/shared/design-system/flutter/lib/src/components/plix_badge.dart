// Hand-written. Nav badge and dot (component.badge in tokens.json, CR-13). Library tab (received items),
// Me tab (status change), the S16 Requests row. Primary, never red: a new file is good news. badgeTheme
// sets the colours, sizes and offset; counts are tabular and cap at 99+.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import 'plix_format.dart';

class PlixNavBadge extends StatelessWidget {
  const PlixNavBadge({super.key, required this.child, this.count = 0, this.dot = false, this.semanticLabel});

  /// The nav icon (or row icon) to badge.
  final Widget child;

  /// Real count; 0 hides the badge unless [dot].
  final int count;

  /// A status change with no count (Me tab).
  final bool dot;

  /// Defaults to "{count} new" / "New".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bool visible = dot || count > 0;
    final String text = PlixFormat.badge(count);
    return Semantics(
      label: visible ? (semanticLabel ?? (dot ? 'New' : '${PlixFormat.count(count)} new')) : null,
      child: Badge(
        isLabelVisible: visible,
        label: dot ? null : ExcludeSemantics(child: Text(text)),
        child: child,
      ),
    );
  }
}
