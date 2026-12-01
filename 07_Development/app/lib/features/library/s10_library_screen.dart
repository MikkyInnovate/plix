import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
import '../../ui/press_scale.dart';
import '../guide/guide_progress.dart';
import '../guide/guide_tip.dart';
import '../me/s66_activity_screen.dart' show RecentlyDeletedLink;
import '../video/saved_videos_row.dart';
import 'widgets/arrange_sheet.dart';
import 'widgets/bookshelf_view.dart';
import 'widgets/library_filter.dart';
import 'widgets/library_menu.dart';
import 'widgets/resource_sheet.dart';
import 's16_shared_screen.dart' show openSharedItem;

/// S10 · Library, with its other three filters S16 Shared, S14 Bookmarks and S15 Downloads on the same page: the Fit
/// capsule (n050 D) over book covers on shelves (n064 B).
class S10LibraryScreen extends StatefulWidget {
  const S10LibraryScreen({super.key, required this.session, this.initialTab = 0});

  final AppSession session;

  /// 0 Documents, 1 Shared, 2 Bookmarks, 3 Downloads.
  final int initialTab;

  @override
  State<S10LibraryScreen> createState() => _S10LibraryScreenState();
}

/// [custom] is the person's own order (Arrange), kept as the order of [AppSession.documents].
enum _Sort { updated, name, size, custom }

class _S10LibraryScreenState extends State<S10LibraryScreen> {
  late int _tab = widget.initialTab;
  int _dir = 1;
  bool _searching = false;
  _Sort get _sort => _Sort.values.asNameMap()[widget.session.librarySort] ?? _Sort.updated;
  bool _backupDismissed = false;
  final TextEditingController _search = TextEditingController();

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
    if (oldWidget.initialTab != widget.initialTab) _setTab(widget.initialTab);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    _search.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  void _setTab(int i) {
    if (i == _tab) return;
    setState(() {
      _dir = i > _tab ? 1 : -1;
      _tab = i;
    });
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _search.clear();
    });
  }

  Future<void> _newFolder() async {
    final name = (await showPlixTextFieldDialog(context, title: 'New folder', fieldLabel: 'Folder name', confirmLabel: 'Create', cancelLabel: 'Cancel'))?.trim();
    if (name == null || name.isEmpty || !mounted) return;
    if (widget.session.folders.any((f) => f.name.toLowerCase() == name.toLowerCase())) {
      return showPlixSnack(context, 'You already have a $name folder. Try another name.'); // S10-folder v=taken
    }
    widget.session.addFolder(name);
  }

  String get _query => _search.text.trim().toLowerCase();

  bool _matches(ShelfBook b) =>
      _query.isEmpty || '${b.title} ${b.label} ${b.search}'.toLowerCase().contains(_query);

  int get _newShared => widget.session.signedIn ? widget.session.sharedItems.where((i) => i.isRequest).length : 0;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    // Its own overlay, so a book being pulled stays under the document that slides over it.
    return Overlay.wrap(
      child: Scaffold(
        backgroundColor: px.background,
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            PlixLargeTitleAppBar(
              title: 'Library',
              actions: [
                PlixAppBarAction(icon: PlixIcons.search, label: 'Search your documents', onPressed: _toggleSearch),
              ],
              // common.js sortMenu: a choice of one with the tick after the label, a divider, then New folder
              overflow: LibraryMenuButton(
                tooltip: 'Sort and new folder',
                icon: PlixIcons.sort,
                color: px.ink,
                items: () => [
                  for (final (s, label) in const [(_Sort.updated, 'Last updated'), (_Sort.name, 'Name'), (_Sort.size, 'Size')])
                    LibraryMenuEntry(label: label, checked: _sort == s, onSelected: () => widget.session.setLibrarySort(s.name)),
                  // Choosing it (again) opens Arrange; the shelf takes the order on Done.
                  LibraryMenuEntry(label: 'My order', checked: _sort == _Sort.custom, onSelected: _arrange),
                  const LibraryMenuEntry.divider(),
                  LibraryMenuEntry(label: 'New folder', icon: PlixIcons.folderAdd, onSelected: _newFolder),
                ],
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _FilterBar(
                color: px.background,
                child: GuideTipAnchor(place: GuidePlace.library, child: LibraryFilter(selected: _tab, onSelected: _setTab, sharedCount: _newShared)),
              ),
            ),
            if (_searching)
              SliverToBoxAdapter(
                child: _SearchIn(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
                    child: PlixSearchField(
                      hint: 'Course, title or topic', // common.js wireLibrarySearch; "Search this tab" is its spoken name
                      filled: true,
                      inkFocus: true, // Mikky's pick, 2026-12-01: quiet ink, as in the prototype
                      autofocus: true,
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: reduce ? PlixMotion.reduced.duration : PlixMotion.tabSwitch.duration,
                switchInCurve: PlixMotion.tabSwitch.curve,
                switchOutCurve: PlixMotion.tabSwitch.curve.flipped,
                transitionBuilder: (child, a) {
                  if (reduce) return FadeTransition(opacity: a, child: child);
                  final incoming = child.key == ValueKey(_tab);
                  return FadeTransition(
                    opacity: a,
                    child: AnimatedBuilder(
                      animation: a,
                      builder: (context, c) => Transform.translate(
                        offset: Offset((1 - a.value) * PlixSpace.s8 * (incoming ? _dir : -_dir), 0),
                        child: c,
                      ),
                      child: child,
                    ),
                  );
                },
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    for (final p in previous) Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: p)),
                    if (current != null) current,
                  ],
                ),
                child: KeyedSubtree(key: ValueKey(_tab), child: _panel(context)),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: PlixNavDock.listBottomPad(context, scan: true))),
          ],
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) => switch (_tab) {
        1 => _shared(context),
        // Study videos bookmarked in the focus player: a "Videos" row on top, nothing when there are none.
        2 => SavedVideosRow(below: (context, hasVideos) => _bookmarks(context, hasVideos: hasVideos)),
        3 => _downloads(context),
        _ => _documents(context),
      };

  /// Shelves narrowed by search, or the line that says nothing matched.
  Widget _shelves(BuildContext context, List<ShelfBook> books, {List<ShelfBox> boxes = const [], required String label}) {
    final hits = books.where(_matches).toList();
    final boxHits = boxes.where((b) => _query.isEmpty || b.name.toLowerCase().contains(_query)).toList();
    if (hits.isEmpty && boxHits.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: PlixSpace.s7, horizontal: PlixSpace.insetScreen),
        child: Text(
          'Nothing here matches “${_search.text.trim()}”.',
          textAlign: TextAlign.center,
          style: PlixType.bodyMedium.copyWith(color: PlixTheme.of(context).inkMuted),
        ),
      );
    }
    return BookshelfView(books: hits, boxes: boxHits, label: label);
  }

  // ---------- Documents (S10) ----------
  static String _codeOf(PlixDocument d) {
    if (d.courseCode.isNotEmpty) return d.courseCode.toUpperCase();
    if (d.folder != null && d.folder!.isNotEmpty) return d.folder!.toUpperCase();
    final m = RegExp(r'\b([A-Z]{2,4}\s*\d{2,4}[A-Z]?)\b', caseSensitive: false).firstMatch(d.title);
    return m != null ? m.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase() : d.title;
  }

  static String _when(DateTime d) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hm = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (DateTime.now().difference(d).inDays < 7) return '${days[d.weekday - 1]} $hm';
    return '${d.day} ${months[d.month - 1]}';
  }

  IconData? _flagOf(PlixDocument d) {
    if (widget.session.signedIn && d.sync == 'failed') return PlixIcons.alert;
    if (widget.session.signedIn && d.sync == 'waiting') return PlixIcons.clock;
    if (d.status == 'live') return PlixIcons.globe;
    if (d.status == 'review') return PlixIcons.clock;
    return null;
  }

  Widget _documents(BuildContext context) {
    final docs = [...widget.session.documents];
    final folders = widget.session.folders;
    if (docs.isEmpty && folders.isEmpty) {
      final empty = ShelfEmpty(
        art: 's10-empty-library',
        headline: 'Scan your first class.',
        body: 'Each subject stays one document.',
        actions: [
          PlixQuietButton(dark: true, icon: PlixIcons.scan, label: 'Scan', onTap: () => context.push(R.s20)),
          PlixQuietButton(icon: PlixIcons.fileImport, label: 'Import PDF', onTap: () => context.push(R.s22)),
        ],
      );
      if (widget.session.trash.isEmpty) return empty;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [empty, _deletedLink(context)]);
    }
    _sorted(docs);
    final clusters = _clusters(docs);
    final books = [
      for (final MapEntry(key: code, value: group) in clusters.entries)
        if (group.length == 1)
          _documentBook(context, group.first)
        else
          ShelfBook(
            id: 'cluster_$code',
            title: code,
            label: ShelfBook.labelFor(code),
            pages: group.fold(0, (a, d) => a + d.pages),
            sub: PlixFormat.countNoun(group.length, 'document', 'documents'),
            meta: PlixFormat.countNoun(group.length, 'document', 'documents'),
            look: BookLook.of(code),
            pagePath: group.first.id,
            search: group.map((d) => d.title).join(' '),
            actions: [('Arrange', _arrange)],
            onOpen: () => context.push('/library/folder/${Uri.encodeComponent(code)}'),
          ),
    ];
    final boxes = [
      for (final f in folders)
        ShelfBox(
          name: f.name,
          count: widget.session.documents.where((d) => d.folder == f.name).length,
          onOpen: () => context.push('/library/folder/${Uri.encodeComponent(f.id)}'),
        ),
    ];
    final stuck = widget.session.signedIn
        ? docs.where((d) => (d.sync == 'failed' || d.sync == 'waiting') && (_query.isEmpty || d.title.toLowerCase().contains(_query))).toList()
        : const <PlixDocument>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.session.signedIn && widget.session.documents.length >= 3 && !_backupDismissed && _query.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
            child: _BackupPrompt(
              onBackUp: () => context.push('${R.s05}?reason=backup'),
              onDismiss: () => setState(() => _backupDismissed = true),
            ),
          ),
        _shelves(context, books, boxes: boxes, label: 'Your documents'),
        if (stuck.isNotEmpty) const SizedBox(height: PlixSpace.s4),
        for (final d in stuck) _SyncLine(d),
        if (widget.session.trash.isNotEmpty && _query.isEmpty) _deletedLink(context),
      ],
    );
  }

  /// "Recently deleted · 2" under the shelves, only while something is there.
  Widget _deletedLink(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s7, PlixSpace.insetScreen, 0),
        child: RecentlyDeletedLink(count: widget.session.trash.length, onTap: () => context.push(R.s67Library)),
      );

  void _sorted(List<PlixDocument> docs) {
    switch (_sort) {
      case _Sort.updated:
        docs.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case _Sort.name:
        docs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case _Sort.size:
        docs.sort((a, b) => b.mb.compareTo(a.mb));
      case _Sort.custom:
        break; // the stored order
    }
  }

  /// One book per course: several documents of one course share a binder that opens its folder. A binder stands
  /// where its first document would.
  static Map<String, List<PlixDocument>> _clusters(List<PlixDocument> docs) {
    final clusters = <String, List<PlixDocument>>{};
    for (final d in docs) {
      clusters.putIfAbsent(_codeOf(d), () => []).add(d);
    }
    return clusters;
  }

  /// Arrange (sort menu "My order", or Arrange in a book's hold sheet): the shelf as it stands, every book, search or
  /// not. Done saves the order and switches the shelf to My order, with Undo.
  Future<void> _arrange() async {
    final session = widget.session;
    final docs = [...session.documents];
    if (docs.length < 2) {
      if (docs.isNotEmpty) session.setLibrarySort(_Sort.custom.name);
      return;
    }
    _sorted(docs);
    final items = [
      for (final MapEntry(key: code, value: group) in _clusters(docs).entries)
        if (group.length == 1)
          () {
            final d = group.first;
            final label = ShelfBook.labelFor(d.title, courseCode: d.courseCode);
            return ArrangeItem(
              id: d.id,
              title: d.title,
              meta: '${PlixFormat.countNoun(d.pages, 'page', 'pages')}, updated ${_when(d.updatedAt)}',
              look: BookLook.of(label),
              docIds: [d.id],
            );
          }()
        else
          ArrangeItem(
            id: 'cluster_$code',
            title: code,
            meta: PlixFormat.countNoun(group.length, 'document', 'documents'),
            look: BookLook.of(code),
            docIds: [for (final d in group) d.id],
          ),
    ];
    final order = await showArrangeSheet(context, items);
    if (order == null || !mounted) return;
    final was = [for (final d in session.documents) d.id];
    final wasSort = session.librarySort;
    session.setDocumentOrder(order);
    showPlixSnack(context, 'Shelf arranged', action: 'Undo', onAction: () {
      session.setDocumentOrder(was);
      session.setLibrarySort(wasSort);
    });
  }

  ShelfBook _documentBook(BuildContext context, PlixDocument d) {
    final label = ShelfBook.labelFor(d.title, courseCode: d.courseCode);
    return ShelfBook(
      id: d.id,
      title: d.title,
      label: label,
      pages: d.pages,
      look: BookLook.of(label),
      flag: _flagOf(d),
      meta: '${PlixFormat.countNoun(d.pages, 'page', 'pages')} · ${d.mb} MB, updated ${_when(d.updatedAt)}',
      pagePath: d.id,
      lines: [
        if (d.status == 'live') const PlixStatus(kind: PlixStatusKind.live),
        if (d.status == 'review') const PlixStatus(kind: PlixStatusKind.review),
      ],
      actions: [
        if (widget.session.documents.length > 1) ('Arrange', _arrange),
        ('Delete', () => _deleteDoc(d)), // Mikky, 2026-12-01: delete from the long-press sheet
      ],
      onOpen: () => context.push('/library/doc/${d.id}'),
    );
  }

  /// The same confirm as the document page's Delete (S12): it goes to Recently deleted for 30 days, and a published
  /// version stays public.
  Future<void> _deleteDoc(PlixDocument d) async {
    final live = d.status == 'live';
    final ok = await showPlixConfirmDialog(
      context,
      title: 'Delete ${d.title}?',
      body: 'It moves to Recently deleted for 30 days, then it’s deleted for good. You can restore it from there.'
          '${live ? '\n\nA published version stays public until you make it private.' : ''}',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final session = widget.session;
    session.deleteDocument(d.id);
    showPlixSnack(context, 'Moved to Recently deleted', action: 'Undo', onAction: () => session.restoreFromTrash(d.id));
  }

  // ---------- Shared with me (S16) ----------
  Widget _shared(BuildContext context) {
    if (!widget.session.signedIn) {
      return const ShelfEmpty(
        art: 's16-empty-shared',
        headline: 'Files your friends send you land here.',
        body: 'People send files to a Tag. You get yours the first time you publish or send.',
      );
    }
    final items = widget.session.sharedItems;
    final requests = items.where((i) => i.isRequest).toList();
    final files = items.where((i) => !i.isRequest).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (requests.isNotEmpty) _RequestsRow(requests: requests, onTap: () => context.push(R.s17)),
        if (files.isEmpty)
          ShelfEmpty(
            art: 's16-empty-shared',
            headline: 'Files your friends send you land here.',
            body: widget.session.tagHandle == null ? null : 'Friends send to your Tag, ${widget.session.tagHandle}.',
          )
        else
          _shelves(
            context,
            [
              for (final i in files)
                () {
                  final label = ShelfBook.labelFor(i.title);
                  return ShelfBook(
                    id: i.id,
                    title: i.title,
                    label: label,
                    pages: i.pages,
                    look: BookLook.of(label),
                    meta: '${PlixFormat.countNoun(i.pages, 'page', 'pages')} · ${i.mb} MB',
                    note: i.note,
                    who: Wrap(
                      spacing: PlixSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PlixTagChip(emoji: i.sender.emoji, handle: i.sender.handle, color: PlixTagColors.byId(i.sender.colorId)),
                        Text(_when(i.date), style: PlixType.bodySmall.copyWith(color: PlixTheme.of(context).inkMuted)),
                      ],
                    ),
                    talk: PlixTagAvatar(
                      emoji: i.sender.emoji,
                      color: PlixTagColors.byId(i.sender.colorId),
                      handle: i.sender.handle,
                      size: PlixSpace.s8,
                    ),
                    search: i.sender.handle,
                    onOpen: () => openSharedItem(context, widget.session, i), // received files open via their signed link
                  );
                }(),
            ],
            label: 'Shared with me',
          ),
      ],
    );
  }

  // ---------- Bookmarks (S14) ----------
  /// [hasVideos]: whether the Videos row sits above (null while that's still loading).
  Widget _bookmarks(BuildContext context, {bool? hasVideos}) {
    final px = PlixTheme.of(context);
    final saved = widget.session.savedResources;
    if (saved.isEmpty) {
      if (hasVideos == null) return const SizedBox.shrink();
      // only videos so far: the shelf art under the Videos row read as "nothing here" (Mikky, 2026-12-01); a quiet line
      if (hasVideos) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s7, PlixSpace.insetScreen, 0),
          child: Text('Resources you bookmark in Explore show up here too.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
        );
      }
      return ShelfEmpty(
        art: 's14-empty-saved',
        headline: 'Save resources from Explore.',
        actions: [PlixQuietButton(dark: true, icon: PlixIcons.navExplore, label: 'Explore', onTap: () => context.go(R.s30))],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.session.signedIn)
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
            child: Text('Saved on this phone', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
          ),
        _shelves(
          context,
          [
            for (final r in saved)
              () {
                final ready = widget.session.downloadedResources.any((d) => d.id == r.id);
                return _resourceBook(
                  r,
                  flag: ready ? PlixIcons.download : null,
                  meta: '${r.formattedType} · ${PlixFormat.countNoun(r.pages, 'page', 'pages')}',
                  lines: [if (ready) const _ReadyOffline()],
                  peek: () => showResourceSheet(context,
                      session: widget.session, resource: r, shelf: ResourceShelf.bookmarks, onRemove: () => _removeBookmark(r), onOpen: (offline) => _openResource(r, offline)),
                  onOpen: () => context.push('/explore/r/${r.id}'),
                );
              }(),
          ],
          label: 'Bookmarks',
        ),
      ],
    );
  }

  // ---------- Downloads (S15) ----------
  Widget _downloads(BuildContext context) {
    final got = widget.session.downloadedResources;
    if (got.isEmpty) {
      return const ShelfEmpty(art: 's15-empty-downloads', headline: 'Downloads you make show up here, ready offline.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StorageCard(mb: got.fold<double>(0, (a, r) => a + r.mb)),
        _shelves(
          context,
          [
            for (final r in got)
              _resourceBook(
                r,
                sub: r.formattedSize,
                meta: '${PlixFormat.countNoun(r.pages, 'page', 'pages')} · ${r.formattedSize}',
                lines: const [_ReadyOffline()],
                peek: () => showResourceSheet(context,
                    session: widget.session, resource: r, shelf: ResourceShelf.downloads, onRemove: () => _deleteDownload(r), onOpen: (offline) => _openResource(r, offline)),
                talk: IconButton(
                  tooltip: 'Delete download, ${r.title}',
                  onPressed: () => _deleteDownload(r),
                  icon: Icon(PlixIcons.del, color: PlixTheme.of(context).ink),
                ),
                onOpen: () => context.push('/viewer/resource/${r.id}'),
              ),
          ],
          label: 'Downloads',
        ),
      ],
    );
  }

  void _deleteDownload(PlixResource r) {
    widget.session.toggleDownloadResource(r);
    showPlixSnack(context, 'Download deleted', action: 'Undo', onAction: () => widget.session.toggleDownloadResource(r));
  }

  /// On the phone it opens in the reader, no connection needed; otherwise the resource page, as a tap on the book does.
  void _openResource(PlixResource r, bool offline) => context.push(offline ? '/viewer/resource/${r.id}' : '/explore/r/${r.id}');

  void _removeBookmark(PlixResource r) {
    widget.session.toggleSaveResource(r);
    showPlixSnack(context, 'Bookmark removed', action: 'Undo', onAction: () => widget.session.toggleSaveResource(r));
  }

  ShelfBook _resourceBook(
    PlixResource r, {
    required VoidCallback onOpen,
    VoidCallback? peek,
    IconData? flag,
    String? sub,
    String? meta,
    List<Widget> lines = const [],
    List<(String, VoidCallback)> actions = const [],
    Widget? talk,
  }) {
    final label = ShelfBook.labelFor(r.title, courseCode: r.courseCode, pastQuestions: r.formattedType == 'Past questions');
    return ShelfBook(
      id: r.id,
      title: r.title,
      label: label,
      pages: r.pages,
      look: BookLook.of(label),
      flag: flag,
      sub: sub,
      meta: meta,
      lines: lines,
      actions: actions,
      talk: talk,
      search: '${r.formattedType} ${r.by.handle}',
      peek: peek,
      onOpen: onOpen,
      who: PlixTagChip(emoji: r.by.emoji, handle: r.by.handle, color: PlixTagColors.byId(r.by.colorId)),
    );
  }
}

class _FilterBar extends SliverPersistentHeaderDelegate {
  const _FilterBar({required this.child, required this.color});

  final Widget child;
  final Color color;

  @override
  double get minExtent => PlixSpace.s11;
  @override
  double get maxExtent => PlixSpace.s11;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => ColoredBox(color: color, child: child);

  @override
  bool shouldRebuild(_FilterBar old) => old.child != child || old.color != color;
}

/// The search field drops in 6 dp as it fades (common.js wireLibrarySearch).
class _SearchIn extends StatelessWidget {
  const _SearchIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: PlixMotion.stateChange.duration,
      curve: PlixMotion.stateChange.curve,
      builder: (context, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, -PlixSpace.s3 * (1 - v)), child: c)),
      child: child,
    );
  }
}

class _ReadyOffline extends StatelessWidget {
  const _ReadyOffline();

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(PlixIcons.download, size: PlixIcon.md, color: px.ink),
        const SizedBox(width: PlixSpace.s2),
        Text('Ready offline', style: PlixType.bodyMedium.copyWith(color: px.ink)),
      ],
    );
  }
}

/// The words the cover's small mark stands for, under the shelf.
class _SyncLine extends StatelessWidget {
  const _SyncLine(this.d);

  final PlixDocument d;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final failed = d.sync == 'failed';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
        child: Row(
          children: [
            Icon(failed ? PlixIcons.alert : PlixIcons.clock, size: PlixIcon.md, color: failed ? Theme.of(context).colorScheme.error : px.inkMuted),
            const SizedBox(width: PlixSpace.s3),
            Expanded(
              child: Text(
                failed ? '${d.title} didn’t back up.' : '${d.title} is waiting to back up.',
                style: PlixType.bodyMedium.copyWith(color: px.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupPrompt extends StatelessWidget {
  const _BackupPrompt({required this.onBackUp, required this.onDismiss});

  final VoidCallback onBackUp;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Container(
      // `.px-prompt` (components.css): 16 dp padding, 64 dp art, 12 dp gap; the Library's action is near-black
      padding: const EdgeInsetsDirectional.only(start: PlixC.promptCardPadding, top: PlixC.promptCardPadding, end: PlixSpace.s4, bottom: PlixSpace.s4),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixC.promptCardRadius)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PlixArt('s05-reason-backup', cover: true, width: PlixC.promptCardArtSize, height: PlixC.promptCardArtSize),
          const SizedBox(width: PlixC.promptCardGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Back up your documents', style: PlixType.titleMedium.copyWith(color: px.ink)),
                const SizedBox(height: PlixSpace.s2),
                Text('Sign in to back up. Your documents stay private.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                Transform.translate(
                  offset: Offset(Directionality.of(context) == TextDirection.rtl ? PlixC.buttonTextPaddingX : -PlixC.buttonTextPaddingX, 0),
                  child: TextButton(
                    onPressed: onBackUp,
                    style: TextButton.styleFrom(
                      foregroundColor: px.ink,
                      padding: const EdgeInsets.symmetric(horizontal: PlixC.buttonTextPaddingX),
                      overlayColor: Colors.transparent,
                    ),
                    child: const Text('Back up'),
                  ),
                ),
              ],
            ),
          ),
          // `.px-prompt .px-iconbtn`: pulled 8 dp up, its tap area into the card's padding
          Transform.translate(
            offset: const Offset(0, -PlixSpace.s4),
            child: SizedBox.square(
              dimension: PlixC.promptCardDismissSize,
              child: IconButton(tooltip: 'Dismiss', onPressed: onDismiss, icon: Icon(PlixIcons.close, color: px.inkMuted)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestsRow extends StatelessWidget {
  const _RequestsRow({required this.requests, required this.onTap});

  final List<PlixSharedItem> requests;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final first = requests.first.sender.handle;
    final others = requests.length - 1;
    // S16 a-pile `.reqrow`: 56 dp art, 12 dp padding and gap, a hairline under the row
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s5),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: px.line, width: PlixC.menuBorderWidth))),
        child: Row(
          children: [
            const PlixArt('s16-requests-row', cover: true, width: PlixSpace.s12),
            const SizedBox(width: PlixSpace.s5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Requests (${PlixFormat.count(requests.length)})', style: PlixType.titleMedium.copyWith(color: px.ink)),
                  Text(
                    others == 0
                        ? '$first wants to send you a file'
                        : '$first and ${PlixFormat.countNoun(others, 'other', 'others')} want to send you files',
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                  ),
                ],
              ),
            ),
            Icon(PlixIcons.chev, size: PlixIcon.lg, color: px.inkMuted),
          ],
        ),
      ),
    );
  }
}

/// Only what the app can measure: its own downloads. The phone's total and free space need a native call (S15 n070).
class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.mb});

  final double mb;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final size = mb < 1024 ? '${mb.toStringAsFixed(1)} MB' : '${(mb / 1024).toStringAsFixed(1)} GB';
    return Container(
      margin: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
      padding: const EdgeInsets.all(PlixSpace.s6),
      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
      child: Row(
        children: [
          Expanded(child: Text('Downloads', style: PlixType.titleSmall.copyWith(color: px.ink))),
          Text(size, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
        ],
      ),
    );
  }
}
