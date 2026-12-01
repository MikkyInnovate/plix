import 'dart:io';

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/material_download_service.dart';
import '../../../core/services/open_tracker.dart';
import '../../../core/services/resource_file_type.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/sheet_page.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/plix_state.dart';
import '../../../ui/share_origin.dart';
import '../../../ui/uploader_avatar.dart';
import 'bookshelf_view.dart';

/// Which shelf the resource was held on.
enum ResourceShelf { bookmarks, downloads }

/// The hold sheet for a resource on Bookmarks (S14) or Downloads (S15). Mikky, 30 Nov: "They should be able to download
/// on their phone too." What it is, who shared it, one full-width Open, then the quiet things you can do with it, in
/// S32's words: Download (into Plix's offline Downloads, the same path S32 uses), Save to phone (the iOS share sheet /
/// Files) and Remove.
Future<void> showResourceSheet(
  BuildContext context, {
  required AppSession session,
  required PlixResource resource,
  required ResourceShelf shelf,
  required VoidCallback onRemove,
  required void Function(bool offline) onOpen,
}) {
  return showPlixSheet<void>(
    context,
    builder: (ctx) => _ResourceSheet(session: session, res: resource, shelf: shelf, onRemove: onRemove, onOpen: onOpen),
  );
}

class _ResourceSheet extends StatefulWidget {
  const _ResourceSheet({required this.session, required this.res, required this.shelf, required this.onRemove, required this.onOpen});

  final AppSession session;
  final PlixResource res;
  final ResourceShelf shelf;
  final VoidCallback onRemove;

  /// [offline]: it's on the phone, so the reader; otherwise the resource page.
  final void Function(bool offline) onOpen;

  @override
  State<_ResourceSheet> createState() => _ResourceSheetState();
}

class _ResourceSheetState extends State<_ResourceSheet> {
  File? _file;

  /// 0–1 while the file comes down, for Download or for Save to phone.
  double? _progress;
  bool _forPhone = false;
  int? _stoppedAt;

  PlixResource get _res => widget.res;
  bool get _offline => _file != null || widget.session.downloadedResources.any((r) => r.id == _res.id);
  bool get _inDownloads => widget.session.downloadedResources.any((r) => r.id == _res.id);

  @override
  void initState() {
    super.initState();
    MaterialDownloadService.getCachedFile(_res.id).then((f) {
      if (mounted && f != null) setState(() => _file = f);
    }, onError: (Object _) {});
  }

  Future<File?> _fetch({required bool forPhone}) async {
    setState(() {
      _progress = 0;
      _forPhone = forPhone;
      _stoppedAt = null;
    });
    try {
      final f = await MaterialDownloadService.downloadMaterial(_res.id, onProgress: (p) {
        if (mounted) setState(() => _progress = p.clamp(0.0, 1.0));
      });
      if (mounted) setState(() => _file = f);
      return f;
    } catch (_) {
      if (mounted) setState(() => _stoppedAt = ((_progress ?? 0) * 100).round());
      return null;
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  /// Into Plix's Downloads, ready offline (as S32's Download).
  Future<void> _download() async {
    final f = await _fetch(forPhone: false);
    if (f == null) return;
    OpenTracker.recordOpen(_res.id, title: _res.title); // counts towards the publisher's helped, as S32; never blocks
    if (!_inDownloads) widget.session.toggleDownloadResource(_res, localPath: f.path);
    if (mounted) setState(() {});
  }

  /// Out of Plix: the share sheet, where Save to Files and other apps are. The file comes down first if it isn't here.
  Future<void> _saveToPhone(BuildContext button) async {
    final f = _file ?? await _fetch(forPhone: true);
    if (f == null || !button.mounted) return;
    try {
      final kind = await ResourceFileType.of(f);
      final typed = await ResourceFileType.typedCopy(f, kind, name: _res.title);
      if (!button.mounted) return;
      await Share.shareXFiles([XFile(typed.path)], subject: _res.title, sharePositionOrigin: shareOrigin(button));
    } catch (_) {
      if (mounted) showPlixSnack(context, 'We couldn’t open the share sheet. Try again.');
    }
  }

  void _open() {
    Navigator.pop(context);
    widget.onOpen(_offline);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final res = _res;
    final label = ShelfBook.labelFor(res.title, courseCode: res.courseCode, pastQuestions: res.formattedType == 'Past questions');
    final note = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final busy = _progress != null;
    final pct = ((_progress ?? 0) * 100).round();
    final bookmarks = widget.shelf == ResourceShelf.bookmarks;

    Widget? status;
    if (busy) {
      status = Semantics(
        liveRegion: true,
        child: PlixLinearProgress(value: _progress, label: _forPhone ? 'Getting the file' : 'Downloading', valueLabel: '$pct%'),
      );
    } else if (_stoppedAt != null) {
      status = Row(children: [
        const PlixArt('s32-download-failed', width: PlixSpace.s10, height: PlixSpace.s9),
        const SizedBox(width: PlixSpace.s3),
        Expanded(child: Semantics(liveRegion: true, child: Text('Download stopped at $_stoppedAt%.', style: note))),
      ]);
    } else if (_offline) {
      status = Row(children: [
        Icon(PlixIcons.download, size: PlixIcon.sm, color: px.inkMuted),
        const SizedBox(width: PlixSpace.s3),
        Expanded(child: Text('Ready offline · ${res.formattedSize}', style: note)),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PlixArt(BookLook.of(label).art, cover: true, width: PlixSpace.s12, height: PlixSpace.s12),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(res.title, style: PlixType.headlineSmall.copyWith(color: px.ink))),
                  const SizedBox(height: PlixSpace.s2),
                  Text(
                    '${res.formattedType} · ${PlixFormat.countNoun(res.pages, 'page', 'pages')}',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                  ),
                  const SizedBox(height: PlixSpace.s4),
                  Semantics(
                    label: res.by.handle == '@plix' ? '${res.by.handle}, Plix library' : 'Shared by ${res.by.handle}',
                    excludeSemantics: true,
                    child: Row(
                      children: [
                        UploaderAvatar(by: res.by, size: PlixSpace.s8),
                        const SizedBox(width: PlixSpace.s3),
                        Flexible(child: Text(res.by.handle, style: PlixType.labelMedium.copyWith(color: px.ink))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (status != null) ...[const SizedBox(height: PlixSpace.s5), status],
        const SizedBox(height: PlixSpace.s6),
        PlixQuietButton(
          dark: true,
          expand: true,
          icon: PlixIcons.navLibrary,
          label: bookmarks && _offline ? 'Open offline' : 'Open',
          onTap: _open,
        ),
        const SizedBox(height: PlixSpace.s2),
        if (bookmarks && !_inDownloads)
          PlixListRow(
            leading: const PlixRowIcon(icon: PlixIcons.download),
            title: _stoppedAt != null && !_forPhone ? 'Try the download again' : 'Download · ${res.formattedSize}',
            onTap: busy ? null : _download,
          ),
        Builder(
          builder: (button) => PlixListRow(
            leading: const PlixRowIcon(icon: PlixIcons.export),
            title: 'Save to phone',
            onTap: busy ? null : () => _saveToPhone(button),
          ),
        ),
        PlixListRow(
          leading: const PlixRowIcon(icon: PlixIcons.del),
          title: bookmarks ? 'Remove bookmark' : 'Remove download',
          onTap: busy
              ? null
              : () {
                  Navigator.pop(context);
                  widget.onRemove();
                },
        ),
      ],
    );
  }
}
