import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// iPhone type sizes (Mikky, 2026-11-30): the DS scale is Android's (28 large title, 16 body), which reads a size
/// small on an iPhone. On iOS each DS size maps to its iOS counterpart (34 large title, 17 body), then the person's
/// own Text Size setting applies on top. Android keeps the DS sizes.
class IosTypeScaler extends TextScaler {
  const IosTypeScaler(this.system);

  /// The phone's own text-size setting.
  final TextScaler system;

  // DS size → iOS size (Apple's Large Title 34, Title 1 28, Title 2 22, Title 3 20, Body 17, Subhead 15, Footnote 13, Caption 12).
  static const Map<int, double> _map = {
    11: 12, 12: 13, 13: 14, 14: 15, 15: 16, 16: 17, 18: 20, 20: 22, 22: 24, 24: 28, 28: 34, 32: 38, 36: 40,
  };

  static double ios(double size) {
    final whole = size.round();
    return whole == size ? (_map[whole] ?? size * 17 / 16) : size * 17 / 16;
  }

  @override
  double scale(double fontSize) => system.scale(ios(fontSize));

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => system.textScaleFactor * 17 / 16;

  @override
  bool operator ==(Object other) => other is IosTypeScaler && other.system == system;

  @override
  int get hashCode => Object.hash(IosTypeScaler, system);
}

/// Puts [IosTypeScaler] under the app on iPhone only.
Widget iosTypeScale(BuildContext context, Widget child) {
  if (defaultTargetPlatform != TargetPlatform.iOS) return child;
  final mq = MediaQuery.of(context);
  if (mq.textScaler is IosTypeScaler) return child;
  return MediaQuery(data: mq.copyWith(textScaler: IosTypeScaler(mq.textScaler)), child: child);
}
