import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../data/models/models.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/spread_tile.dart';

/// One tile of the course wall (S30 A · Course wall): the course sticker, its code, name and how many resources it has.
/// Chosen, the near-black grows out of the sticker.
class CourseClusterCard extends StatelessWidget {
  const CourseClusterCard({
    super.key,
    required this.item,
    required this.isSelected,
    required this.onTap,
    this.isTall = false,
  });

  final CourseClusterItem item;
  final bool isSelected;
  final VoidCallback onTap;

  /// The first tile: two rows tall, with the big sticker.
  final bool isTall;

  /// Row height: space-14 + space-9.
  static const double rowHeight = PlixSpace.s14 + PlixSpace.s9;

  static Rect _small(Size s) => Rect.fromLTWH(s.width - PlixSpace.s5 - PlixSpace.s12, PlixSpace.s5, PlixSpace.s12, PlixSpace.s12);

  static Rect _big(Size s) {
    const double d = PlixSpace.s14 + PlixSpace.s10;
    return Rect.fromLTWH(s.width - PlixSpace.s6 - d, PlixSpace.s6, d, d);
  }

  static String countLabel(int n) => n > 0 ? PlixFormat.countNoun(n, 'resource', 'resources') : 'Coming soon';

  String get _artId {
    final a = item.stickerAsset;
    final i = a.indexOf('illustrations/');
    if (i < 0 || !a.endsWith('.svg')) return 'subjects/computer-science';
    return a.substring(i + 'illustrations/'.length, a.length - 4);
  }

  @override
  Widget build(BuildContext context) {
    final count = countLabel(item.resourcesCount);
    return SpreadTile(
      selected: isSelected,
      onTap: onTap,
      semanticLabel: '${item.code}, ${item.title}, $count',
      artRect: isTall ? _big : _small,
      art: PlixArt(_artId),
      builder: (context, ink, muted) {
        final sub = PlixType.bodySmall.copyWith(color: muted, fontFeatures: PlixType.tabular);
        return Container(
          constraints: BoxConstraints(minHeight: isTall ? rowHeight * 2 + PlixSpace.s4 : rowHeight),
          width: double.infinity,
          padding: const EdgeInsets.all(PlixSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isTall) const SizedBox(height: PlixSpace.s14 + PlixSpace.s10 + PlixSpace.s4),
              Padding(
                padding: EdgeInsetsDirectional.only(end: isTall ? 0 : PlixSpace.s12), // clear of the 48 dp sticker at its 12 dp inset
                // one line always: a long code shrinks a little rather than breaking ("CHM / 102")
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item.code,
                    maxLines: 1,
                    softWrap: false,
                    style: (isTall ? PlixType.headlineMedium : PlixType.headlineSmall).copyWith(color: ink, fontFeatures: PlixType.tabular),
                  ),
                ),
              ),
              // small tiles: the title keeps clear of the sticker too, or it runs under it (Mikky, 2026-11-30)
              Padding(
                padding: EdgeInsetsDirectional.only(end: isTall ? 0 : PlixSpace.s12), // clear of the 48 dp sticker at its 12 dp inset
                child: Text(item.title, style: sub, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              Text(count, style: sub),
            ],
          ),
        );
      },
    );
  }
}
