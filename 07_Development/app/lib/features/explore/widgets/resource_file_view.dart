import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/resource_file_type.dart';
import '../../../ui/share_origin.dart';
import 'resource_file_card.dart';

/// S33 for a resource that isn't a PDF (Word, PowerPoint, Excel, images, video …; the library is mixed).
///
/// - Image: the image, pinch to zoom, on every platform.
/// - iPhone, anything QuickLook reads: Apple's QuickLook opens straight away, full screen (Word and PowerPoint drawn
///   natively, slides page by page); closing it closes the viewer too, so Open → Done lands back on S32.
/// - Otherwise (Android Office files, unknown types): the file's type and size and "Open with…", which hands it to the
///   apps on the phone that can read it.
class ResourceFileView extends StatefulWidget {
  const ResourceFileView({super.key, required this.file, required this.kind, required this.title});

  final File file;
  final ResourceFileKind kind;
  final String title;

  @override
  State<ResourceFileView> createState() => _ResourceFileViewState();
}

class _ResourceFileViewState extends State<ResourceFileView> {
  bool _opening = false;

  bool get _native => QuickLook.available && widget.kind.quickLookable && !widget.kind.isImage;

  @override
  void initState() {
    super.initState();
    if (_native) WidgetsBinding.instance.addPostFrameCallback((_) => _openNative(closeAfter: true));
  }

  Future<void> _openNative({bool closeAfter = false}) async {
    if (_opening) return;
    setState(() => _opening = true);
    var shown = false;
    try {
      final typed = await ResourceFileType.typedCopy(widget.file, widget.kind, name: widget.title);
      shown = await QuickLook.open(typed.path);
    } catch (e) {
      debugPrint('QuickLook open: $e'); // the button must come back, not stay disabled
    }
    if (!mounted) return;
    setState(() => _opening = false);
    if (shown && closeAfter && context.canPop()) context.pop();
  }

  Future<void> _openWith(BuildContext button) async {
    try {
      final typed = await ResourceFileType.typedCopy(widget.file, widget.kind, name: widget.title);
      if (!button.mounted) return;
      await Share.shareXFiles([XFile(typed.path)], subject: widget.title, sharePositionOrigin: shareOrigin(button));
    } catch (e) {
      debugPrint('Open with failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Scaffold(
      backgroundColor: px.surfaceContainer,
      appBar: AppBar(
        backgroundColor: px.background,
        elevation: 0,
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Close viewer', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
        titleSpacing: 0,
        title: Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
        actions: [
          Builder(
            builder: (button) => IconButton(icon: Icon(PlixIcons.share, color: px.ink), tooltip: 'Share', onPressed: () => _openWith(button)),
          ),
          const SizedBox(width: PlixC.appBarPaddingX),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(PlixSpace.s1 / 2),
          child: Container(height: PlixSpace.s1 / 2, color: px.line),
        ),
      ),
      body: SafeArea(child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (widget.kind.isImage) {
      return InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Image.file(
            widget.file,
            fit: BoxFit.contain,
            semanticLabel: widget.title,
            errorBuilder: (context, error, stack) => ResourceFileCard(kind: widget.kind, bytes: _bytes),
          ),
        ),
      );
    }
    return Builder(
      builder: (button) => ResourceFileCard(
        kind: widget.kind,
        bytes: _bytes,
        onOpen: _native ? (_opening ? null : () => _openNative()) : () => _openWith(button),
        openLabel: _native ? 'Open' : 'Open with…',
      ),
    );
  }

  int? get _bytes {
    try {
      return widget.file.lengthSync();
    } catch (_) {
      return null;
    }
  }
}
