import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../ui/plix_slot_art.dart';
import '../../ui/plix_state.dart';
import '../explore/widgets/plix_material_card.dart';
import 's60_me_screen.dart' show MeSection;
import 'widgets/tag_header.dart';

/// S61 · Public profile: the Tag is the hero, real numbers only, then what they shared. Your own handle shows your own
/// numbers; anyone else's come from their profile row.
class S61PublicProfileScreen extends StatefulWidget {
  const S61PublicProfileScreen({super.key, required this.session, required this.profileId});

  final AppSession session;
  final String profileId;

  @override
  State<S61PublicProfileScreen> createState() => _S61PublicProfileScreenState();
}

class _S61PublicProfileScreenState extends State<S61PublicProfileScreen> {
  PlixProfile? _profile;
  bool _loading = true;

  /// Set when the server answered that nobody has this handle.
  bool _gone = false;

  String get _clean => widget.profileId.replaceAll('@', '');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = widget.session.userProfile;
    if (_clean == 'me' || _clean == me.handle.replaceAll('@', '')) {
      _profile = me;
      _loading = false;
      return;
    }
    if (!_loading) setState(() => _loading = true);
    try {
      final rows = await SupabaseConfig.client.from('profiles').select().inFilter('handle', [_clean, '@$_clean']).limit(1);
      if (!mounted) return;
      final list = rows as List;
      setState(() {
        _loading = false;
        _gone = list.isEmpty;
        if (list.isNotEmpty) {
          final m = list.first as Map<String, dynamic>;
          _profile = PlixProfile(
            handle: '@$_clean',
            emoji: (m['emoji'] ?? '').toString(),
            colorId: (m['avatar_colour'] ?? m['colour_id'] ?? m['color_id'] ?? 'butter').toString(),
            university: (m['university'] ?? '').toString(),
            points: (m['points'] as num?)?.toInt() ?? 0,
            helpedCount: (m['helped_count'] as num?)?.toInt() ?? 0,
          );
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<PlixResource> get _resources {
    final seen = <String>{};
    return [
      for (final r in [...widget.session.savedResources, ...widget.session.downloadedResources])
        if (r.by.handle.replaceAll('@', '') == _clean && seen.add(r.id)) r,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final p = _profile;
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        toolbarHeight: PlixC.appBarHeight,
        leading: IconButton(tooltip: 'Back', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
      ),
      body: _loading
          ? const _Skeleton()
          : p == null
              ? PlixState(
                  headline: _gone ? 'Nobody uses that handle.' : 'This profile didn’t load.',
                  body: _gone ? null : 'Check your connection, then try again.',
                  actions: [if (!_gone) PlixQuietButton(icon: PlixIcons.refresh, label: 'Retry', onTap: _load)],
                )
              : ListView(
                  padding: EdgeInsets.only(bottom: PlixNavDock.listBottomPad(context)),
                  children: [
                    TagHeader(
                      emoji: p.emoji,
                      colorId: p.colorId,
                      handle: p.handle,
                      university: p.university,
                      contributor: p.points > 0,
                      stats: [
                        (PlixFormat.count(p.points), PlixFormat.plural(p.points, 'Point', 'Points')),
                        (PlixFormat.count(p.helpedCount), PlixFormat.plural(p.helpedCount, 'Student helped', 'Students helped')),
                      ],
                    ),
                    MeSection(_resources.length == 1 ? 'Shared resource' : 'Shared resources'),
                    if (_resources.isEmpty)
                      PlixState(
                        artWidget: (w) => PlixSlotArt('s61-empty-slot', handle: p.handle, emoji: p.emoji, colour: p.colorId, width: w),
                        headline: 'Nothing published yet.',
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                        child: Column(
                          children: [
                            for (final r in _resources) PlixMaterialCard(resource: r, session: widget.session, onTap: () => context.push('/explore/r/${r.id}')),
                          ],
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading profile',
        child: Column(
          children: [
            const SizedBox(height: PlixSpace.s4),
            const PlixSkeleton(width: PlixC.profileHeaderAvatarSize, height: PlixC.profileHeaderAvatarSize, radius: PlixC.profileHeaderAvatarSize * PlixRadius.tagRatio),
            const SizedBox(height: PlixSpace.s6),
            const PlixSkeleton(width: PlixSpace.s14 * 2, height: PlixC.skeletonTitleHeight),
            const SizedBox(height: PlixSpace.s4),
            const PlixSkeleton(width: PlixSpace.s14 * 3),
            const SizedBox(height: PlixSpace.s9),
            for (var i = 0; i < 3; i++) const PlixSkeletonRow(),
          ],
        ),
      );
}
