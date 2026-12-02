import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../data/models/models.dart';

/// Who shared it: their Tag, or the Plix symbol for the Plix library (@plix) (Mikky, 2026-11-30: "our own default icon").
class UploaderAvatar extends StatelessWidget {
  const UploaderAvatar({super.key, required this.by, required this.size});

  final PlixProfile by;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (by.handle == '@plix') {
      return SvgPicture.asset('assets/images/logo/symbol/plix-symbol.svg', width: size, height: size, semanticsLabel: 'Plix');
    }
    return PlixTagAvatar(emoji: by.emoji, color: PlixTagColors.byId(by.colorId), handle: by.handle, size: size);
  }
}
