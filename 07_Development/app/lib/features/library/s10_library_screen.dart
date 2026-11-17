import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import 'widgets/bookshelf_view.dart';

/// S10 · Library Screen
/// Features the 4 pill tabs [Documents, Shared, Bookmarks, Downloads] with
/// spring capsule switching, bookshelf arrangements, empty states,
/// single search textfield under the tabs, and floating scanner FAB.
class S10LibraryScreen extends StatefulWidget {
  const S10LibraryScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S10LibraryScreen> createState() => _S10LibraryScreenState();
}

class _S10LibraryScreenState extends State<S10LibraryScreen> {
  int _activeTab = 0; // 0 = Documents, 1 = Shared, 2 = Bookmarks, 3 = Downloads
  int? _pressedTab;
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  static const _tabs = [
    {
      'key': 'documents',
      'label': 'Documents',
      'icon': PhosphorIconsRegular.fileText,
      'iconActive': PhosphorIconsFill.fileText,
    },
    {
      'key': 'shared',
      'label': 'Shared',
      'icon': PhosphorIconsRegular.users,
      'iconActive': PhosphorIconsFill.users,
    },
    {
      'key': 'bookmarks',
      'label': 'Bookmarks',
      'icon': PhosphorIconsRegular.bookmarkSimple,
      'iconActive': PhosphorIconsFill.bookmarkSimple,
    },
    {
      'key': 'downloads',
      'label': 'Downloads',
      'icon': PhosphorIconsRegular.downloadSimple,
      'iconActive': PhosphorIconsFill.downloadSimple,
    },
  ];

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void didUpdateWidget(S10LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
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
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top App Bar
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

            // 4 Pill Tabs in Grey Container with Bouncy Spring switching
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: _buildSpringTabCapsule(px, dark),
            ),

            // Search Bar: positioned UNDER the tabs (Image 4), single textfield
            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: PlixType.bodyMedium.copyWith(color: px.ink),
                  decoration: InputDecoration(
                    hintText: 'Search documents',
                    hintStyle: TextStyle(color: px.inkMuted, fontSize: 15),
                    prefixIcon: Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      color: px.inkMuted,
                      size: 20,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: px.surfaceContainerLow,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: px.searchBorder, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide(color: px.searchBorder, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: Color(0xFF9C27B0), width: 1.5),
                    ),
                  ),
                ),
              ),

            // Active Tab Content Area
            Expanded(
              child: _buildActiveTabContent(px, dark),
            ),
          ],
        ),
      ),
    );
  }

  /// Spring Capsule Tab Bar with Tactile Press Bounce and Sliding Thumb
  Widget _buildSpringTabCapsule(PlixThemeData px, bool dark) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: px.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: px.hairline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;
          const slotWidth = 46.0;
          final activeWidth = (totalWidth - (slotWidth * (_tabs.length - 1))).clamp(slotWidth, totalWidth);
          final thumbLeft = (_activeTab * slotWidth).clamp(0.0, totalWidth - activeWidth);

          return Stack(
            children: [
              // Sliding Active Pill Thumb with Shadow
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                left: thumbLeft,
                top: 0,
                bottom: 0,
                width: activeWidth,
                child: AnimatedScale(
                  scale: _pressedTab != null ? 0.96 : 1.0,
                  duration: const Duration(milliseconds: 140),
                  curve: _pressedTab != null ? Curves.easeOutCubic : Curves.easeOutBack,
                  child: Container(
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF2C2C2E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: dark ? 0.25 : 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Interactive Tab Buttons
              Row(
                children: _tabs.asMap().entries.map((entry) {
                  final i = entry.key;
                  final tab = entry.value;
                  final isSelected = i == _activeTab;
                  final isPressed = _pressedTab == i;
                  final width = isSelected ? activeWidth : slotWidth;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) {
                      setState(() => _pressedTab = i);
                      HapticFeedback.lightImpact();
                    },
                    onTapUp: (_) {
                      setState(() => _pressedTab = null);
                      if (!isSelected) {
                        HapticFeedback.selectionClick();
                        setState(() => _activeTab = i);
                      }
                    },
                    onTapCancel: () {
                      setState(() => _pressedTab = null);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutBack,
                      width: width,
                      height: 40,
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: isPressed ? 0.90 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        curve: isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? (tab['iconActive'] as IconData) : (tab['icon'] as IconData),
                              color: isSelected ? px.ink : px.inkMuted,
                              size: 19,
                            ),
                            ClipRect(
                              child: AnimatedAlign(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.centerLeft,
                                widthFactor: isSelected ? 1.0 : 0.0,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 240),
                                  opacity: isSelected ? 1.0 : 0.0,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: Text(
                                      tab['label'] as String,
                                      style: TextStyle(
                                        color: px.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Builds the content according to the active tab
  Widget _buildActiveTabContent(PlixThemeData px, bool dark) {
    switch (_activeTab) {
      case 0:
        return _buildDocumentsTab(px, dark);
      case 1:
        return _buildSharedTab(px, dark);
      case 2:
        return _buildBookmarksTab(px, dark);
      case 3:
        return _buildDownloadsTab(px, dark);
      default:
        return _buildDocumentsTab(px, dark);
    }
  }

  // --------------------------------------------------------------------------
  // TAB 0: DOCUMENTS
  // --------------------------------------------------------------------------
  Widget _buildDocumentsTab(PlixThemeData px, bool dark) {
    final docs = widget.session.documents;

    if (docs.isEmpty) {
      return _buildEmptyState(
        illustrationAsset: dark
            ? 'assets/images/illustrations/s10-empty-library-dark.svg'
            : 'assets/images/illustrations/s10-empty-library.svg',
        title: 'No documents yet',
        subtitle: 'Scan your notebook pages or import a PDF to start your shelf.',
        px: px,
      );
    }

    // Cluster documents dynamically by course code or folder
    final Map<String, List<PlixDocument>> clusters = {};
    for (final doc in docs) {
      final String code;
      if (doc.courseCode.isNotEmpty) {
        code = doc.courseCode.toUpperCase();
      } else if (doc.folder != null && doc.folder!.isNotEmpty) {
        code = doc.folder!.toUpperCase();
      } else {
        final match = RegExp(r'\b([A-Z]{2,4}\s*\d{2,4}[A-Z]?)\b', caseSensitive: false).firstMatch(doc.title);
        code = match != null ? match.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase() : doc.title;
      }
      clusters.putIfAbsent(code, () => []).add(doc);
    }

    final shelfBinders = <PlixDocument>[];
    for (final entry in clusters.entries) {
      final code = entry.key;
      final clusterDocs = entry.value;
      if (clusterDocs.length == 1) {
        shelfBinders.add(clusterDocs.first.copyWith(courseCode: code));
      } else {
        final totalMb = clusterDocs.fold<double>(0.0, (sum, d) => sum + d.mb);
        shelfBinders.add(
          PlixDocument(
            id: 'cluster_$code',
            title: code,
            courseCode: code,
            pages: clusterDocs.length,
            mb: double.parse(totalMb.toStringAsFixed(1)),
            updatedAt: clusterDocs.first.updatedAt,
            status: 'private',
            folder: code,
          ),
        );
      }
    }

    return BookshelfView(
      documents: shelfBinders,
      onOpenDocument: (binder) {
        final cluster = clusters[binder.courseCode];
        if (cluster != null && cluster.length > 1) {
          context.push('/library/folder/${Uri.encodeComponent(binder.courseCode)}');
        } else if (cluster != null && cluster.isNotEmpty) {
          context.push('/library/doc/${cluster.first.id}');
        } else {
          context.push('/library/doc/${binder.id}');
        }
      },
    );
  }

  // --------------------------------------------------------------------------
  // TAB 1: SHARED (Images 1 & 6)
  // --------------------------------------------------------------------------
  Widget _buildSharedTab(PlixThemeData px, bool dark) {
    final isSignedIn = widget.session.signedIn;

    if (!isSignedIn) {
      return _buildSharedEmptyState(px, dark);
    }

    final sharedItems = widget.session.sharedItems;
    final requests = sharedItems.where((i) => i.isRequest).toList();
    final sharedDocs = sharedItems
        .where((i) => !i.isRequest)
        .map((i) => PlixDocument(
              id: i.id,
              title: i.title,
              pages: i.pages,
              mb: i.mb,
              updatedAt: i.date,
              status: 'private',
            ))
        .toList();

    if (sharedDocs.isEmpty) {
      if (requests.isNotEmpty) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: _buildRequestsBanner(px, dark, requests),
            ),
            Expanded(child: _buildSharedEmptyState(px, dark)),
          ],
        );
      }
      return _buildSharedEmptyState(px, dark);
    }

    return BookshelfView(
      documents: sharedDocs,
      topHeader: requests.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: _buildRequestsBanner(px, dark, requests),
            )
          : null,
      onOpenDocument: (doc) {
        context.go('/library/doc/${doc.id}');
      },
      emptyState: _buildSharedEmptyState(px, dark),
    );
  }

  /// Requests banner matching Image 6: Mailbox icon, requests count, chevron
  Widget _buildRequestsBanner(PlixThemeData px, bool dark, List<PlixSharedItem> requests) {
    final count = requests.length;
    final firstSender = requests.isNotEmpty ? requests.first.sender.handle : '';
    final subtitle = requests.length == 1
        ? '$firstSender wants to send you a file'
        : '$firstSender and ${count - 1} others want to send you files';

    return GestureDetector(
      onTap: () => context.push('/library/shared/requests'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2C2C2E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: px.hairline),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Mailbox sticker
            SvgPicture.asset(
              dark
                  ? 'assets/images/covers/s16-requests-row-dark.svg'
                  : 'assets/images/covers/s16-requests-row.svg',
              width: 40,
              height: 40,
              placeholderBuilder: (_) => Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF165B67),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(PhosphorIconsRegular.mailbox, color: Colors.white, size: 24),
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Requests ($count)',
                    style: TextStyle(
                      color: px.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: px.inkMuted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Icon(
              PhosphorIconsRegular.caretRight,
              color: px.inkMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  /// Shared Empty State matching Image 1: shelf with two bookends & open notebook sticker
  Widget _buildSharedEmptyState(PlixThemeData px, bool dark) {
    return Column(
      children: [
        const SizedBox(height: 24),
        // Shelf with illustration between two bookends (Image 1)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Left bookend
              _buildShelfBookend(isReversed: false),
              const SizedBox(width: 8),

              // Center illustration: s16-empty-shared.svg
              SvgPicture.asset(
                dark
                    ? 'assets/images/illustrations/s16-empty-shared-dark.svg'
                    : 'assets/images/illustrations/s16-empty-shared.svg',
                height: 120,
              ),
              const SizedBox(width: 8),

              // Right bookend (reversed L-bracket)
              _buildShelfBookend(isReversed: true),
            ],
          ),
        ),

        // Ledge
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE4E4E4),
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        const SizedBox(height: 28),

        // Text matching Image 1
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(
                'Files your friends send you land here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: px.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'People send files to a Tag. You get yours the first time you publish or send.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: px.inkMuted,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // TAB 2: BOOKMARKS (Image 3)
  // --------------------------------------------------------------------------
  Widget _buildBookmarksTab(PlixThemeData px, bool dark) {
    final saved = widget.session.savedResources;

    if (saved.isEmpty) {
      return _buildEmptyState(
        illustrationAsset: dark
            ? 'assets/images/illustrations/s14-empty-saved-dark.svg'
            : 'assets/images/illustrations/s14-empty-saved.svg',
        title: 'No bookmarks yet',
        subtitle: 'Bookmark notes from Explore to read them offline.',
        px: px,
      );
    }

    final bookmarkedDocs = saved
        .map((r) => PlixDocument(
              id: r.id,
              title: r.title,
              pages: r.pages,
              mb: r.mb,
              updatedAt: DateTime.now(),
              status: 'private',
            ))
        .toList();

    return BookshelfView(
      documents: bookmarkedDocs,
      topHeader: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
        child: Row(
          children: [
            Icon(
              PhosphorIconsRegular.deviceMobile,
              size: 16,
              color: px.inkMuted,
            ),
            const SizedBox(width: 6),
            Text(
              'Saved on this phone',
              style: TextStyle(
                color: px.inkMuted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
      onOpenDocument: (doc) {
        final isDownloaded = widget.session.downloadedResources.any((r) => r.id == doc.id);
        if (!isDownloaded) {
          context.push('/explore/r/${doc.id}');
        } else {
          context.go('/library/doc/${doc.id}');
        }
      },
      emptyState: _buildEmptyState(
        illustrationAsset: dark
            ? 'assets/images/illustrations/s14-empty-saved-dark.svg'
            : 'assets/images/illustrations/s14-empty-saved.svg',
        title: 'No bookmarks yet',
        subtitle: 'Bookmark notes from Explore to read them offline.',
        px: px,
      ),
    );
  }

  // --------------------------------------------------------------------------
  // TAB 3: DOWNLOADS (Image 2)
  // --------------------------------------------------------------------------
  Widget _buildDownloadsTab(PlixThemeData px, bool dark) {
    final downloaded = widget.session.downloadedResources;

    if (downloaded.isEmpty) {
      return _buildEmptyState(
        illustrationAsset: dark
            ? 'assets/images/illustrations/s15-empty-downloads-dark.svg'
            : 'assets/images/illustrations/s15-empty-downloads.svg',
        title: 'No downloads yet',
        subtitle: 'Notes you download for offline reading will appear here.',
        px: px,
      );
    }

    // Cluster downloads dynamically by course
    final Map<String, List<PlixResource>> clusters = {};
    for (final res in downloaded) {
      final String code;
      if (res.courseCode.isNotEmpty) {
        code = res.courseCode.toUpperCase();
      } else {
        final match = RegExp(r'\b([A-Z]{2,4}\s*\d{2,4}[A-Z]?)\b', caseSensitive: false).firstMatch(res.title);
        code = match != null
            ? match.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase()
            : (res.subject.isNotEmpty ? res.subject.toUpperCase() : 'GENERAL');
      }
      clusters.putIfAbsent(code, () => []).add(res);
    }

    final shelfBinders = <PlixDocument>[];
    for (final entry in clusters.entries) {
      final code = entry.key;
      final clusterItems = entry.value;
      final totalPages = clusterItems.fold<int>(0, (sum, r) => sum + r.pages);
      final totalMb = clusterItems.fold<double>(0.0, (sum, r) => sum + r.mb);
      shelfBinders.add(
        PlixDocument(
          id: 'dl_cluster_$code',
          title: code,
          courseCode: code,
          pages: clusterItems.length > 1 ? clusterItems.length : totalPages,
          mb: double.parse(totalMb.toStringAsFixed(1)),
          updatedAt: DateTime.now(),
          status: 'private',
          folder: code,
        ),
      );
    }

    return BookshelfView(
      documents: shelfBinders,
      topHeader: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
        child: _buildPhoneStorageCard(px, dark, downloaded),
      ),
      bottomWidget: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Downloaded Materials (${downloaded.length})',
                  style: TextStyle(
                    color: px.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${clusters.length} ${clusters.length == 1 ? "course" : "courses"}',
                  style: TextStyle(
                    color: px.inkMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final entry in clusters.entries) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: px.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: px.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: px.surfaceContainerLow,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(PhosphorIconsRegular.folderSimple, size: 16, color: px.primary),
                              const SizedBox(width: 8),
                              Text(
                                entry.key,
                                style: TextStyle(
                                  color: px.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${entry.value.length} ${entry.value.length == 1 ? "file" : "files"}',
                            style: TextStyle(
                              color: px.inkMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (int i = 0; i < entry.value.length; i++) ...[
                      if (i > 0) Divider(height: 1, thickness: 0.8, color: px.hairline),
                      InkWell(
                        onTap: () => context.push('/viewer/resource/${entry.value[i].id}'),
                        borderRadius: i == entry.value.length - 1
                            ? const BorderRadius.vertical(bottom: Radius.circular(13))
                            : BorderRadius.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: px.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(PhosphorIconsRegular.filePdf, size: 20, color: px.primary),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.value[i].title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: px.ink,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${entry.value[i].formattedType} · ${entry.value[i].formattedSize} · ${entry.value[i].pages} pages',
                                      style: TextStyle(
                                        color: px.inkMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(PhosphorIconsRegular.trash, size: 18, color: px.inkMuted),
                                onPressed: () => widget.session.toggleDownloadResource(entry.value[i]),
                                tooltip: 'Delete download',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      onOpenDocument: (binder) {
        final cluster = clusters[binder.courseCode];
        if (cluster != null && cluster.length > 1) {
          context.push('/library/folder/${Uri.encodeComponent(binder.courseCode)}');
        } else if (cluster != null && cluster.isNotEmpty) {
          context.push('/viewer/resource/${cluster.first.id}');
        } else {
          context.push('/library/doc/${binder.id}');
        }
      },
      emptyState: _buildEmptyState(
        illustrationAsset: dark
            ? 'assets/images/illustrations/s15-empty-downloads-dark.svg'
            : 'assets/images/illustrations/s15-empty-downloads.svg',
        title: 'No downloads yet',
        subtitle: 'Notes you download for offline reading will appear here.',
        px: px,
      ),
    );
  }

  /// Phone storage progress meter card matching Image 2
  Widget _buildPhoneStorageCard(PlixThemeData px, bool dark, List<PlixResource> downloaded) {
    final totalMb = downloaded.fold<double>(0.0, (acc, r) => acc + r.mb);
    final storageLabel = totalMb < 1024
        ? '${totalMb.toStringAsFixed(1)} MB of 32 GB used'
        : '${(totalMb / 1024).toStringAsFixed(2)} GB of 32 GB used';
    final downloadLabel = totalMb < 1024
        ? 'Downloads ${totalMb.toStringAsFixed(1)} MB'
        : 'Downloads ${(totalMb / 1024).toStringAsFixed(2)} GB';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: px.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: px.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Phone storage',
                style: TextStyle(
                  color: px.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                storageLabel,
                style: TextStyle(
                  color: px.inkMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Multi-segment progress bar
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Row(
              children: [
                // Downloads
                Container(
                  width: totalMb > 0 ? (totalMb / 32000 * 300).clamp(6.0, 260.0) : 0.0,
                  decoration: BoxDecoration(
                    color: dark ? Colors.white : const Color(0xFF1C1B1F),
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(5)),
                  ),
                ),
                // Other
                Container(
                  width: 28,
                  color: const Color(0xFF8E8E93),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Legend row
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _buildLegendDot(dark ? Colors.white : const Color(0xFF1C1B1F), downloadLabel, px),
              _buildLegendDot(const Color(0xFF8E8E93), 'Other 1.0 GB', px),
              _buildLegendDot(const Color(0xFFC7C7CC), 'Free 31 GB', px),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label, PlixThemeData px) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(color: px.inkMuted, fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  /// General Empty State with Shelf Ledge & Bookends
  Widget _buildEmptyState({
    required String illustrationAsset,
    required String title,
    required String subtitle,
    required PlixThemeData px,
  }) {
    return Column(
      children: [
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildShelfBookend(isReversed: false),
              const SizedBox(width: 8),
              SvgPicture.asset(illustrationAsset, height: 110),
              const SizedBox(width: 8),
              _buildShelfBookend(isReversed: true),
            ],
          ),
        ),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE4E4E4),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: px.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: px.inkMuted,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShelfBookend({bool isReversed = false}) {
    return SizedBox(
      height: 90,
      width: 24,
      child: Stack(
        children: [
          Positioned(
            left: isReversed ? null : 0,
            right: isReversed ? 0 : null,
            bottom: 0,
            child: Container(
              width: 6,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFBDBDBD),
                borderRadius: BorderRadius.vertical(top: Radius.circular(2)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              width: 22,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFFBDBDBD),
                borderRadius: BorderRadius.horizontal(
                  left: isReversed ? const Radius.circular(2) : Radius.zero,
                  right: isReversed ? Radius.zero : const Radius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
