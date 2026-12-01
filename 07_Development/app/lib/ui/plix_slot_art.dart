import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../core/session.dart';
import 'plix_art.dart';

/// Art with a kiss-cut slot for a real Tag (05b slots.json): the drawing never carries somebody else's handle.
class PlixSlotArt extends StatelessWidget {
  const PlixSlotArt(this.id, {super.key, required this.handle, required this.emoji, required this.colour, required this.width});

  /// The signed-in student's own Tag.
  PlixSlotArt.me(this.id, AppSession session, {super.key, required this.width})
      : handle = session.tagHandle,
        emoji = session.tagEmoji,
        colour = session.tagColour;

  final String id;
  final String? handle, emoji, colour;
  final double width;

  /// (aspect, slot centre, Tag height, widest chip): fractions of the width but for the centre's y (of the height).
  static const Map<String, (double, Offset, double, double)> _slots = {
    's41-live-slot': (220 / 312, Offset(0.6282, 0.7273), 0.1731, 200 / 312),
    's17-request-slot': (220 / 312, Offset(0.4808, 0.488), 0.1538, 268 / 312),
    't3-helped-slot': (280 / 312, Offset(0.5, 0.6071), 0.2436, 280 / 312),
    't4-rank-hero': (300 / 312, Offset(0.4808, 0.4467), 0.2244, 280 / 312),
    's60-empty-publications-slot': (220 / 312, Offset(0.6346, 0.7273), 0.1603, 196 / 312),
    's61-empty-slot': (220 / 312, Offset(0.3333, 0.5091), 0.109, 176 / 312),
  };

  @override
  Widget build(BuildContext context) {
    final (aspect, centre, th, max) = _slots[id]!;
    final handle = this.handle;
    return SizedBox(
      width: width,
      height: width * aspect,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: PlixArt(id)),
          if (handle != null)
            Positioned(
              left: width * centre.dx,
              top: width * aspect * centre.dy,
              child: FractionalTranslation(
                translation: const Offset(-0.5, -0.5),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width * max),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MediaQuery.withNoTextScaling(
                      child: PlixTagSticker(
                        emoji: emoji ?? '',
                        handle: handle,
                        color: PlixTagColors.byId(colour ?? 'butter'),
                        scale: width * th / PlixC.tagChipHeight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
