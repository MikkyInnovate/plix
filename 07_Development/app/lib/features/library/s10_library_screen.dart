import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import 'widgets/bookshelf_view.dart';

/// S10 · Library Screen (Image 1 from prototype)
/// Features the Bookshelf with standing spines, bookends, shelf ledge,
/// and the 4 pill tabs [Documents, Shared, Saved, Downloads].
class S10LibraryScreen extends StatefulWidget {
  const S10LibraryScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S10LibraryScreen> createState() => _S10LibraryScreenState();
}

class _S10LibraryScreenState extends State<S10LibraryScreen> {
  int _activeTab = 0; // 0 = Documents, 1 = Shared, 2 = Saved, 3 = Downloads
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSortMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(PhosphorIconsRegular.clock),
                title: const Text('Newest first'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.textAa),
                title: const Text('Title (A-Z)'),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.files),
                title: const Text('Page count'),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final allDocs = widget.session.documents;

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top App Bar matching Image 1
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Library',
                    style: PlixType.headlineLarge.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _searching ? PhosphorIconsRegular.x : PhosphorIconsRegular.magnifyingGlass,
                          color: px.ink,
                          size: 24,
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
                        icon: Icon(
                          PhosphorIconsRegular.arrowsDownUp,
                          color: px.ink,
                          size: 24,
                        ),
                        onPressed: _showSortMenu,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Search Bar if toggled
            if (_searching)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: px.surfaceContainerLow,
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

            // 4 Pill Tabs in Grey Container matching Image 1:
            // [📄 Documents] [👥 Shared] [🔖] [📥]
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFEFF0),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    // Tab 0: Documents
                    Expanded(
                      flex: 4,
                      child: _buildTabPill(
                        index: 0,
                        icon: PhosphorIconsRegular.fileText,
                        label: 'Documents',
                        selected: _activeTab == 0,
                        onTap: () => setState(() => _activeTab = 0),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Tab 1: Shared
                    Expanded(
                      flex: 3,
                      child: _buildTabPill(
                        index: 1,
                        icon: PhosphorIconsRegular.users,
                        label: 'Shared',
                        selected: _activeTab == 1,
                        onTap: () => context.push(R.s16),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Tab 2: Saved (Bookmark icon)
                    Expanded(
                      flex: 2,
                      child: _buildTabPill(
                        index: 2,
                        icon: PhosphorIconsRegular.bookmarkSimple,
                        label: '',
                        selected: _activeTab == 2,
                        onTap: () => context.push(R.s14),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Tab 3: Downloads (Tray / Download icon)
                    Expanded(
                      flex: 2,
                      child: _buildTabPill(
                        index: 3,
                        icon: PhosphorIconsRegular.tray,
                        label: '',
                        selected: _activeTab == 3,
                        onTap: () => context.push(R.s15),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content Area: The Bookshelf View matching Image 1
            Expanded(
              child: BookshelfView(
                documents: allDocs,
                onOpenDocument: (doc) {
                  context.push('/library/doc/${doc.id}');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabPill({
    required int index,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.black : const Color(0xFF6B7280),
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.black : const Color(0xFF6B7280),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
