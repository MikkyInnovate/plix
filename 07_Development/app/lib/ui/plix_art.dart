import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A 05b illustration in app chrome: the dark file in dark mode, and without its Orchid backing sheet
/// (Orchid budget, `_shared/app.js` `P.untile`: the first-layer sheet, inset 8 and radius 22, is dropped).
class PlixArt extends StatefulWidget {
  const PlixArt(this.id, {super.key, this.width, this.height, this.fit = BoxFit.contain, this.cover = false});

  /// File name under assets/images/illustrations, without the extension: 's10-empty-library', 'subjects/mathematics'.
  final String id;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// On a book cover or the Library's shelves: the copy without the Orchid sticker shadow (assets/images/covers), if
  /// there is one. Covers keep one file in both themes.
  final bool cover;

  static final Map<String, String> _cache = {};
  static final RegExp _sheet = RegExp(r'<g><rect x="8" y="8"[^>]*rx="22"[^>]*/></g>');

  static String _key(String id, bool dark, bool cover) => '$id|$dark|$cover';

  /// Reads a drawing ahead of a moment that moves it.
  static Future<void> preload(String id, {required bool dark, bool cover = false}) => _read(id, dark: dark, cover: cover);

  static Future<String?> _read(String id, {required bool dark, bool cover = false}) async {
    final key = _key(id, dark, cover);
    final hit = _cache[key];
    if (hit != null) return hit;
    const root = 'assets/images';
    final name = id.split('/').last;
    final subject = id.startsWith('subjects/');
    for (final path in [
      if (cover && (subject || !dark)) '$root/covers/$name.svg',
      if (cover && dark && !subject) '$root/covers/$name-dark.svg',
      if (dark && !(cover && subject)) '$root/illustrations/$id-dark.svg',
      '$root/illustrations/$id.svg',
    ]) {
      try {
        return _cache[key] = (await rootBundle.loadString(path)).replaceFirst(_sheet, '');
      } catch (_) {}
    }
    return null;
  }

  @override
  State<PlixArt> createState() => _PlixArtState();
}

class _PlixArtState extends State<PlixArt> {
  String? _svg;
  String? _key;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(PlixArt old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.cover != widget.cover) _load();
  }

  Future<void> _load() async {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final id = widget.id;
    final key = PlixArt._key(id, dark, widget.cover);
    if (key == _key) return;
    _key = key;
    final hit = PlixArt._cache[key];
    if (hit != null) {
      _svg = hit;
      return;
    }
    final svg = await PlixArt._read(id, dark: dark, cover: widget.cover);
    if (svg != null && mounted && _key == key) setState(() => _svg = svg);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: _svg == null ? null : SvgPicture.string(_svg!, fit: widget.fit),
        ),
      );
}
