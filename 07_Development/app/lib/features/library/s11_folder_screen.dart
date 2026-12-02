import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_scale.dart';
import 'widgets/document_page_image.dart';
import 'widgets/library_menu.dart';

/// S11 · Folder Screen
class S11FolderScreen extends StatefulWidget {
  const S11FolderScreen({
    super.key,
    required this.folderId,
    required this.session,
  });

  final String folderId;
  final AppSession session;

  @override
  State<S11FolderScreen> createState() => _S11FolderScreenState();
}

class _S11FolderScreenState extends State<S11FolderScreen> {
  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void didUpdateWidget(S11FolderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  PlixFolder? _findFolder() {
    try {
      return widget.session.folders.firstWhere(
        (f) => f.id == widget.folderId || f.name.toLowerCase() == widget.folderId.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _rename(PlixFolder folder) async {
    final name = (await showPlixTextFieldDialog(
      context,
      title: 'Rename folder',
      fieldLabel: 'Folder name',
      confirmLabel: 'Save',
      cancelLabel: 'Cancel',
      initialValue: folder.name,
    ))
        ?.trim();
    if (name == null || name.isEmpty || name == folder.name || !mounted) return;
    if (widget.session.folders.any((f) => f.id != folder.id && f.name.toLowerCase() == name.toLowerCase())) {
      return showPlixSnack(context, 'You already have a $name folder. Try another name.');
    }
    widget.session.renameFolder(folder.id, name);
  }

  Future<void> _delete(PlixFolder folder) async {
    final inside = [for (final d in widget.session.documents) if (d.folder == folder.name) d.id];
    final n = inside.length;
    // S11-dialogs copy: the folder goes, its documents go back to Library
    final ok = await showPlixConfirmDialog(
      context,
      title: 'Delete ${folder.name}?',
      body: n == 0
          ? 'This folder is empty.'
          : n == 1
              ? 'The document inside goes back to Library. It isn’t deleted.'
              : 'The ${PlixFormat.count(n)} documents inside go back to Library. None of them are deleted.',
      confirmLabel: 'Delete folder',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final session = widget.session;
    final messenger = ScaffoldMessenger.of(context);
    session.deleteFolder(folder.name);
    context.pop();
    showPlixSnackOn(
      messenger,
      n == 0 ? 'Folder deleted' : 'Folder deleted. Its ${n == 1 ? 'document is' : '${PlixFormat.count(n)} documents are'} in Library.',
      action: 'Undo',
      onAction: () {
        if (!session.folders.any((f) => f.name == folder.name)) session.addFolder(folder.name);
        for (final id in inside) {
          session.moveDocumentToFolder(id, folder.name);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    final folder = _findFolder();
    final rawName = folder?.name ?? widget.folderId;
    final folderName = Uri.decodeComponent(rawName);

    // Aggregate matching documents from session.documents and session.downloadedResources
    final docs = <PlixDocument>[];
    final seenIds = <String>{};

    for (final d in widget.session.documents) {
      final matchesFolder = d.folder != null && d.folder!.trim().toLowerCase() == folderName.trim().toLowerCase();
      final matchesCourse = d.courseCode.isNotEmpty && d.courseCode.trim().toLowerCase() == folderName.trim().toLowerCase();
      final matchesTitle = d.title.toLowerCase().contains(folderName.toLowerCase());
      if (matchesFolder || matchesCourse || matchesTitle) {
        if (seenIds.add(d.id)) {
          docs.add(d);
        }
      }
    }

    for (final r in widget.session.downloadedResources) {
      final rawCourse = r.courseCode.isNotEmpty
          ? r.courseCode
          : (RegExp(r'\b([A-Z]{3}\s*\d{3})\b', caseSensitive: false).firstMatch(r.title)?.group(1) ?? '');
      final matchesCourse = rawCourse.isNotEmpty && rawCourse.trim().toLowerCase() == folderName.trim().toLowerCase();
      final matchesTitle = r.title.toLowerCase().contains(folderName.toLowerCase());
      if (matchesCourse || matchesTitle) {
        if (seenIds.add(r.id)) {
          docs.add(
            PlixDocument(
              id: r.id,
              title: r.title,
              pages: r.pages,
              mb: r.mb,
              updatedAt: DateTime.now(),
              status: 'private',
              courseCode: rawCourse.toUpperCase(),
              folder: folderName,
            ),
          );
        }
      }
    }

    final totalMb = docs.fold<double>(0.0, (sum, d) => sum + d.mb);

    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Back to Library', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
        actions: [
          if (folder != null)
            LibraryMenuButton(
              tooltip: 'Folder options',
              color: px.ink,
              items: () => [
                LibraryMenuEntry(label: 'Rename folder', icon: PlixIcons.rename, onSelected: () => _rename(folder)),
                const LibraryMenuEntry.divider(),
                LibraryMenuEntry(label: 'Delete folder', icon: PlixIcons.del, destructive: true, onSelected: () => _delete(folder)),
              ],
            ),
          const SizedBox(width: PlixC.appBarPaddingX),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: PlixNavDock.listBottomPad(context, scan: true)),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(folderName, style: PlixType.headlineMedium.copyWith(color: px.ink))),
                const SizedBox(height: PlixSpace.s2),
                Text(
                  docs.isEmpty
                      ? 'No documents yet'
                      : '${PlixFormat.countNoun(docs.length, 'document', 'documents')} · ${totalMb.toStringAsFixed(1)} MB',
                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                ),
              ],
            ),
          ),
          if (docs.isEmpty)
            const PlixState(
              art: 's11-empty-folder',
              headline: 'Move documents here.',
              body: 'Open a document, then choose Move to folder in its menu.',
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
              child: LayoutBuilder(builder: (context, box) {
                const gap = PlixSpace.s6;
                final w = (box.maxWidth - gap) / 2;
                return Wrap(
                  spacing: gap,
                  runSpacing: PlixSpace.s8,
                  children: [for (final d in docs) SizedBox(width: w, child: _DocTile(doc: d, onTap: () => context.push('/library/doc/${d.id}')))],
                );
              }),
            ),
        ],
      ),
    );
  }
}

/// A document in a folder: its page on a small pile, then title and real numbers.
class _DocTile extends StatelessWidget {
  const _DocTile({required this.doc, required this.onTap});

  final PlixDocument doc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final meta = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final sheets = doc.pages > 1 ? 2 : 0;
    return PressScale(
      onTap: onTap,
      semanticLabel: '${doc.title}, ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1 / PlixC.cardThumbnailRatio,
            child: Stack(
              children: [
                for (var i = sheets; i >= 0; i--)
                  Positioned(
                    left: i * PlixSpace.s1,
                    top: i * PlixSpace.s1,
                    right: (sheets - i) * PlixSpace.s1,
                    bottom: (sheets - i) * PlixSpace.s1,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(color: PlixPalette.grey0, borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
                      foregroundDecoration: BoxDecoration(
                        border: Border.all(color: px.lineStrong),
                        borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                      ),
                      child: i == 0 ? DocumentPageImage(docId: doc.id, page: 0, total: doc.pages) : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: PlixSpace.s4),
          Text(doc.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleSmall.copyWith(color: px.ink)),
          Text('${doc.mb} MB · ${PlixFormat.countNoun(doc.pages, 'page', 'pages')}', style: meta),
        ],
      ),
    );
  }
}
