import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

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

  void _showRenameDialog(PlixFolder folder) {
    final controller = TextEditingController(text: folder.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Folder name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != folder.name) {
                widget.session.renameFolder(folder.id, newName);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(PlixFolder folder) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete folder?'),
        content: Text(
          'Documents inside "${folder.name}" will be kept in your Library, but the folder will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.session.deleteFolder(folder.id);
              Navigator.pop(ctx);
              context.pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showMenu(PlixFolder folder) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(PhosphorIconsRegular.pencilSimple),
              title: const Text('Rename folder'),
              onTap: () {
                Navigator.pop(ctx);
                _showRenameDialog(folder);
              },
            ),
            const Divider(),
            ListTile(
              leading: Icon(PhosphorIconsRegular.trash, color: Colors.red),
              title: const Text('Delete folder', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _showDeleteDialog(folder);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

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
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          folderName,
          style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (folder != null)
            IconButton(
              icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.ink),
              onPressed: () => _showMenu(folder),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Text(
                  docs.isEmpty
                      ? 'No documents yet'
                      : '${docs.length} ${docs.length == 1 ? "document" : "documents"} · ${totalMb.toStringAsFixed(1)} MB',
                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                ),
              ),
            ),
            if (docs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/images/illustrations/s11-empty-folder${dark ? "-dark" : ""}.svg',
                          width: 140,
                          height: 140,
                          placeholderBuilder: (_) => Icon(PhosphorIconsRegular.folderDashed, size: 80, color: px.primary),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Move documents here.',
                          style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Open a document, then choose Move to folder in its menu.',
                          textAlign: TextAlign.center,
                          style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.82,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = docs[index];
                      return GestureDetector(
                        onTap: () => context.push('/library/doc/${doc.id}'),
                        child: Container(
                          decoration: BoxDecoration(
                            color: px.cardBg,
                            borderRadius: BorderRadius.circular(PlixRadius.card),
                            border: Border.all(color: px.lineStrong),
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: px.canvas,
                                    borderRadius: BorderRadius.circular(PlixRadius.button),
                                  ),
                                  child: Center(
                                    child: Icon(PhosphorIconsRegular.fileText, size: 36, color: px.primary),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                doc.title,
                                style: PlixType.titleSmall.copyWith(
                                  color: px.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${doc.pages} pages · ${doc.mb} MB',
                                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: docs.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
