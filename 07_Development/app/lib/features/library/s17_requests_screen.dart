import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S17 · Requests Screen
/// Matches Image 7 pixel for pixel:
/// - Header banner with pencil/stickers illustration
/// - Request cards with purple sender pill, document thumbnail, note support,
///   Accept / Decline actions, and "They won't know if you decline" footnote.
class S17RequestsScreen extends StatefulWidget {
  const S17RequestsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S17RequestsScreen> createState() => _S17RequestsScreenState();
}

class _S17RequestsScreenState extends State<S17RequestsScreen> {
  late final List<Map<String, dynamic>> _requests;

  @override
  void initState() {
    super.initState();
    // Default requests matching Image 7 and accounting for notes
    _requests = [
      {
        'id': 'req_wanjiru',
        'handle': '@wanjiru',
        'emoji': '🎻',
        'tagColor': const Color(0xFF8E44AD),
        'title': 'SMA 101 past questions 2018–2024',
        'mb': 0.1,
        'pages': 1,
        'time': '1 h ago',
        'note': null, // No note, matching Image 7
      },
      {
        'id': 'req_ade',
        'handle': '@ade',
        'emoji': '🍊',
        'tagColor': const Color(0xFFE56A5E),
        'title': 'CHM 101 tutorial sheet 2',
        'mb': 1.2,
        'pages': 4,
        'time': '3 h ago',
        'note': 'Here are the tutorial solutions from Friday’s practical class!',
      },
    ];
  }

  void _accept(int index) {
    final req = _requests[index];
    setState(() {
      _requests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Accepted ${req['title']}. It’s in Shared with me.'),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => context.pop(),
        ),
      ),
    );
  }

  void _decline(int index) {
    final req = _requests[index];
    setState(() {
      _requests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Declined'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() {
              _requests.insert(index, req);
            });
          },
        ),
      ),
    );
  }

  void _showMoreMenu(BuildContext context, Map<String, dynamic> req) {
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
                leading: const Icon(PhosphorIconsRegular.prohibit, color: Colors.red),
                title: Text('Block ${req['handle']}', style: const TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _requests.remove(req));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Blocked ${req['handle']}')),
                  );
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.flag, color: Theme.of(context).colorScheme.onSurface),
                title: Text('Report ${req['handle']}'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/report/${req['id']}');
                },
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
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink, size: 24),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Requests',
          style: PlixType.headlineMedium.copyWith(
            color: px.ink,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: SafeArea(
        child: _requests.isEmpty
            ? _buildEmptyState(px, dark)
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  // Top Intro Card matching Image 7
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          dark
                              ? 'assets/images/illustrations/s17-request-dark.svg'
                              : 'assets/images/illustrations/s17-request.svg',
                          width: 52,
                          height: 38,
                          placeholderBuilder: (_) => const Icon(PhosphorIconsRegular.tray, size: 36),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'New senders wait here. Nothing opens until you accept.',
                            style: TextStyle(
                              color: px.inkMuted,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Request Cards
                  ..._requests.asMap().entries.map((entry) {
                    final index = entry.key;
                    final req = entry.value;
                    return _buildRequestCard(index, req, px, dark);
                  }),
                ],
              ),
      ),
    );
  }

  Widget _buildRequestCard(int index, Map<String, dynamic> req, PlixThemeData px, bool dark) {
    final hasNote = req['note'] != null && (req['note'] as String).isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: px.hairline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Purple pill tag + "wants to send you a file" + more menu
          Row(
            children: [
              // Sender Tag Pill matching Image 7
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: req['tagColor'] as Color? ?? const Color(0xFF8E44AD),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      req['emoji'] as String,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      req['handle'] as String,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  'wants to send you a file',
                  style: TextStyle(
                    color: px.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              IconButton(
                icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.inkMuted, size: 20),
                onPressed: () => _showMoreMenu(context, req),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),

          // Optional Note Callout (accounts for if request has a note or not)
          if (hasNote) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: px.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: px.hairline),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    PhosphorIconsRegular.chatCircleText,
                    size: 16,
                    color: px.inkMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '“${req['note']}”',
                      style: TextStyle(
                        color: px.ink,
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Document Preview & Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // White document paper preview thumbnail with ruled lines
              _buildDocThumbnail(dark),
              const SizedBox(width: 14),

              // Title and Meta
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req['title'] as String,
                      style: TextStyle(
                        color: px.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${req['mb']} MB · ${req['pages']} page',
                      style: TextStyle(
                        color: px.inkMuted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      req['time'] as String,
                      style: TextStyle(
                        color: px.inkMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Actions Row: Accept pill & Decline text button
          Row(
            children: [
              // Accept button matching Image 7
              GestureDetector(
                onTap: () => _accept(index),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF3E1F47) : const Color(0xFFF9E8F9),
                    borderRadius: BorderRadius.circular(21),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Accept',
                    style: TextStyle(
                      color: dark ? const Color(0xFFD474E6) : const Color(0xFF8E44AD),
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Decline button matching Image 7
              GestureDetector(
                onTap: () => _decline(index),
                child: Text(
                  'Decline',
                  style: TextStyle(
                    color: px.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Footnote matching Image 7
          Text(
            'They won’t know if you decline.',
            style: TextStyle(
              color: px.inkMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// White document page thumbnail simulating printed content
  Widget _buildDocThumbnail(bool dark) {
    return Container(
      width: 68,
      height: 92,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(1, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title line
          Container(height: 4, width: 44, color: const Color(0xFF9E9E9E)),
          const SizedBox(height: 6),
          // Subtitle line
          Container(height: 3, width: 36, color: const Color(0xFFBDBDBD)),
          const SizedBox(height: 8),
          // Body lines
          Container(height: 2.5, width: 50, color: const Color(0xFFE0E0E0)),
          const SizedBox(height: 4),
          Container(height: 2.5, width: 48, color: const Color(0xFFE0E0E0)),
          const SizedBox(height: 4),
          Container(height: 2.5, width: 52, color: const Color(0xFFE0E0E0)),
          const SizedBox(height: 4),
          Container(height: 2.5, width: 42, color: const Color(0xFFE0E0E0)),
          const SizedBox(height: 4),
          Container(height: 2.5, width: 46, color: const Color(0xFFE0E0E0)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(PlixThemeData px, bool dark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              dark
                  ? 'assets/images/illustrations/s17-request-dark.svg'
                  : 'assets/images/illustrations/s17-request.svg',
              width: 80,
              placeholderBuilder: (_) => Icon(PhosphorIconsRegular.tray, size: 64, color: px.inkMuted),
            ),
            const SizedBox(height: 20),
            Text(
              'No requests right now.',
              style: TextStyle(
                color: px.ink,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When someone new sends you a file, it waits here until you say yes.',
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
    );
  }
}
