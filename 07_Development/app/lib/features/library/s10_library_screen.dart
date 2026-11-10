import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';

/// S10 · Library (Documents tab)
class S10LibraryScreen extends StatefulWidget {
  const S10LibraryScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S10LibraryScreen> createState() => _S10LibraryScreenState();
}

class _S10LibraryScreenState extends State<S10LibraryScreen> {
  String? _selectedFolder;
  String _searchQuery = '';
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showNewFolderDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Past questions, Practicals',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                widget.session.addFolder(name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showDocumentOptions(PlixDocument doc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(PhosphorIconsRegular.fileText),
                title: Text(doc.title, style: PlixType.titleMedium),
                subtitle: Text('${doc.pages} pages · ${doc.mb} MB'),
              ),
              const Divider(),
              ListTile(
                leading: Icon(PhosphorIconsRegular.arrowSquareOut),
                title: const Text('Publish to community'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/publish/${doc.id}');
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.paperPlaneTilt),
                title: const Text('Send to classmate'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/send?doc=${doc.id}');
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.pencilSimple),
                title: const Text('Rename document'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showRenameDialog(doc);
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.folderSimple),
                title: const Text('Move to folder'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showMoveToFolderDialog(doc);
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.trash, color: Colors.red),
                title: const Text('Delete', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.session.deleteDocument(doc.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRenameDialog(PlixDocument doc) {
    final controller = TextEditingController(text: doc.title);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename document'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                widget.session.renameDocument(doc.id, controller.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showMoveToFolderDialog(PlixDocument doc) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Move to folder'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              widget.session.moveDocumentToFolder(doc.id, null);
              Navigator.pop(ctx);
            },
            child: const Text('No folder (Library root)'),
          ),
          ...widget.session.folders.map(
            (f) => SimpleDialogOption(
              onPressed: () {
                widget.session.moveDocumentToFolder(doc.id, f.name);
                Navigator.pop(ctx);
              },
              child: Text(f.name),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final allDocs = widget.session.documents;
    final filteredDocs = allDocs.where((d) {
      if (_selectedFolder != null && d.folder != _selectedFolder) {
        return false;
      }
      if (_searchQuery.isNotEmpty && !d.title.toLowerCase().contains(_searchQuery)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Library',
                      style: PlixType.headlineLarge.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            _searching ? PhosphorIconsRegular.x : PhosphorIconsRegular.magnifyingGlass,
                            color: px.ink,
                          ),
                          onPressed: () {
                            setState(() {
                              _searching = !_searching;
                              if (!_searching) {
                                _searchController.clear();
                              }
                            });
                          },
                        ),
                        IconButton(
                          icon: Icon(PhosphorIconsRegular.folderPlus, color: px.ink),
                          onPressed: _showNewFolderDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Search bar if toggled
            if (_searching)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: px.cardBg,
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      border: Border.all(color: px.searchBorder),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(PhosphorIconsRegular.magnifyingGlass, color: px.inkMuted, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            style: PlixType.bodyMedium.copyWith(color: px.ink),
                            decoration: const InputDecoration(
                              hintText: 'Search documents',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 4 Fixed Library Tabs
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    _buildSubTab(
                      label: 'Documents',
                      count: allDocs.length,
                      selected: true,
                      onTap: () {},
                    ),
                    const SizedBox(width: 8),
                    _buildSubTab(
                      label: 'Shared',
                      badge: widget.session.libraryBadge > 0 ? widget.session.libraryBadge : null,
                      selected: false,
                      onTap: () => context.push(R.s16),
                    ),
                    const SizedBox(width: 8),
                    _buildSubTab(
                      label: 'Saved',
                      count: widget.session.savedResources.length,
                      selected: false,
                      onTap: () => context.push(R.s14),
                    ),
                    const SizedBox(width: 8),
                    _buildSubTab(
                      label: 'Downloads',
                      count: widget.session.downloadedResources.length,
                      selected: false,
                      onTap: () => context.push(R.s15),
                    ),
                  ],
                ),
              ),
            ),

            // Folder Chips
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Row(
                  children: [
                    _buildFolderChip(
                      label: 'All',
                      selected: _selectedFolder == null,
                      onTap: () => setState(() => _selectedFolder = null),
                    ),
                    ...widget.session.folders.map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildFolderChip(
                          label: f.name,
                          selected: _selectedFolder == f.name,
                          onTap: () => setState(() => _selectedFolder = f.name),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ActionChip(
                        avatar: Icon(PhosphorIconsRegular.plus, size: 14, color: px.primary),
                        label: Text('New folder', style: TextStyle(color: px.primary)),
                        backgroundColor: px.cardBg,
                        side: BorderSide(color: px.lineStrong),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                        onPressed: _showNewFolderDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Document Grid or Empty State
            if (filteredDocs.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/images/illustrations/s10-empty-library${dark ? "-dark" : ""}.svg',
                          width: 140,
                          height: 140,
                          placeholderBuilder: (_) => Icon(PhosphorIconsRegular.books, size: 80, color: px.primary),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Scan your first class.',
                          style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Each course stays one notebook you keep adding pages to.',
                          textAlign: TextAlign.center,
                          style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => context.push(R.s20),
                              icon: Icon(PhosphorIconsRegular.scan, size: 18),
                              label: const Text('Scan note'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: px.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: () => context.push(R.s22),
                              icon: Icon(PhosphorIconsRegular.fileArrowUp, size: 18),
                              label: const Text('Import PDF'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                              ),
                            ),
                          ],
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
                      final doc = filteredDocs[index];
                      return _buildDocumentPileCard(doc, px, dark);
                    },
                    childCount: filteredDocs.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubTab({
    required String label,
    int? count,
    int? badge,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final px = PlixTheme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlixRadius.card),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? px.cardBg : Colors.transparent,
            borderRadius: BorderRadius.circular(PlixRadius.card),
            border: Border.all(
              color: selected ? px.lineStrong : Colors.transparent,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: PlixType.titleSmall.copyWith(
                  color: selected ? px.ink : px.inkMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: px.primary,
                    borderRadius: BorderRadius.circular(PlixRadius.full),
                  ),
                  child: Text(
                    '$badge',
                    style: PlixType.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else if (count != null && count > 0) ...[
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: PlixType.labelSmall.copyWith(
                    color: px.inkMuted,
                    fontFeatures: PlixType.tabular,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFolderChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final px = PlixTheme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: px.cardBg,
      selectedColor: px.primaryContainer,
      labelStyle: TextStyle(
        color: selected ? px.primary : px.ink,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(color: selected ? px.primary : px.hairline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
    );
  }

  Widget _buildDocumentPileCard(PlixDocument doc, PlixThemeData px, bool dark) {
    return GestureDetector(
      onTap: () => context.push('/library/doc/${doc.id}'),
      onLongPress: () => _showDocumentOptions(doc),
      child: Container(
        decoration: BoxDecoration(
          color: px.cardBg,
          borderRadius: BorderRadius.circular(PlixRadius.card),
          border: Border.all(color: px.hairline, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The "Paper Pile" Layered Preview
            Expanded(
              child: Center(
                child: SizedBox(
                  width: 90,
                  height: 110,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Under sheet 2
                      Positioned(
                        top: 0,
                        right: 2,
                        child: Transform.rotate(
                          angle: 0.05,
                          child: Container(
                            width: 78,
                            height: 100,
                            decoration: BoxDecoration(
                              color: px.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: px.hairline),
                            ),
                          ),
                        ),
                      ),
                      // Under sheet 1
                      Positioned(
                        top: 2,
                        left: 2,
                        child: Transform.rotate(
                          angle: -0.04,
                          child: Container(
                            width: 80,
                            height: 100,
                            decoration: BoxDecoration(
                              color: px.cardBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: px.lineStrong),
                            ),
                          ),
                        ),
                      ),
                      // Top Sheet (Cover)
                      Container(
                        width: 80,
                        height: 100,
                        decoration: BoxDecoration(
                          color: px.cardBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: px.lineStrong),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Course tag mini badge
                            if (doc.courseCode.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: px.primaryContainer,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  doc.courseCode,
                                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: px.primary),
                                ),
                              ),
                            const Spacer(),
                            // Notebook lined lines hint
                            Container(height: 2, color: px.hairline),
                            const SizedBox(height: 4),
                            Container(height: 2, color: px.hairline),
                            const SizedBox(height: 4),
                            Container(height: 2, width: 40, color: px.hairline),
                          ],
                        ),
                      ),
                      // Sync / Live Status badge
                      if (doc.status == 'live')
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: px.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(PhosphorIconsRegular.globe, size: 10, color: Colors.white),
                          ),
                        )
                      else if (doc.sync == 'waiting')
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.amber[700],
                              shape: BoxShape.circle,
                            ),
                            child: Icon(PhosphorIconsRegular.clock, size: 10, color: Colors.white),
                          ),
                        )
                      else if (doc.sync == 'failed')
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.red[700],
                              shape: BoxShape.circle,
                            ),
                            child: Icon(PhosphorIconsRegular.warning, size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Document Title
            Text(
              doc.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlixType.titleSmall.copyWith(
                color: px.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),

            // Metadata: pages, mb
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${doc.pages} pages · ${doc.mb} MB',
                  style: PlixType.bodySmall.copyWith(
                    color: px.inkMuted,
                    fontFeatures: PlixType.tabular,
                  ),
                ),
                GestureDetector(
                  onTap: () => _showDocumentOptions(doc),
                  child: Icon(PhosphorIconsRegular.dotsThreeVertical, size: 16, color: px.inkMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

