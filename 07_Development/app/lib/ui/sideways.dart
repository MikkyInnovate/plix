import 'package:flutter/services.dart';

/// Sideways is allowed while a reader or player is open (the viewer, the focus player); the rest of Plix is upright.
/// Counted, so closing one of two stacked screens (a video opened from a video) doesn't lock the one still showing.
abstract final class Sideways {
  static int _open = 0;

  static void allow() {
    if (_open++ == 0) SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  static void release() {
    if (_open > 0) _open--;
    if (_open == 0) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
}
