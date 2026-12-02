import 'package:flutter/widgets.dart';

/// Where the iOS share sheet comes from. share_plus needs a non-zero rect inside the screen on iOS 26+ (and iPad),
/// or it throws "sharePositionOrigin: argument must be set". Pass the tapped button's context when you have it.
Rect shareOrigin(BuildContext context) {
  final box = context.findRenderObject();
  if (box is RenderBox && box.hasSize && box.attached && box.size.width > 0 && box.size.height > 0) {
    return box.localToGlobal(Offset.zero) & box.size;
  }
  final size = MediaQuery.sizeOf(context);
  return Rect.fromCenter(center: size.center(Offset.zero), width: 1, height: 1);
}
