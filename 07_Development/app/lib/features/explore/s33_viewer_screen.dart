import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S33 · Document Viewer
class S33ViewerScreen extends StatefulWidget {
  const S33ViewerScreen({super.key, required this.session, required this.kind, required this.id});

  final AppSession session;
  final String kind; // 'doc' or 'resource'
  final String id;

  @override
  State<S33ViewerScreen> createState() => _S33ViewerScreenState();
}

class _S33ViewerScreenState extends State<S33ViewerScreen> {
  int _currentPage = 1;
  final int _totalPages = 18;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF161416) : const Color(0xFFF2EFF2),
      appBar: AppBar(
        backgroundColor: dark ? const Color(0xFF1F1C1F) : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Page $_currentPage of $_totalPages',
          style: PlixType.titleMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular),
        ),
        actions: [
          IconButton(
            icon: Icon(PhosphorIconsRegular.magnifyingGlassPlus, color: px.ink),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.shareNetwork, color: px.ink),
            onPressed: () {},
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _totalPages,
        onPageChanged: (p) => setState(() => _currentPage = p + 1),
        itemBuilder: (context, index) {
          final pageNum = index + 1;
          return Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF242024) : Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Page Header simulation
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Plix Class Note', style: TextStyle(fontSize: 10, color: px.inkMuted)),
                      Text('Page $pageNum', style: TextStyle(fontSize: 10, color: px.inkMuted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(height: 2, color: px.primary.withValues(alpha: 0.4)),
                  const SizedBox(height: 20),

                  // Lined paper notes simulation
                  for (int i = 0; i < 16; i++) ...[
                    Container(
                      height: 2,
                      width: i % 4 == 3 ? 180 : double.infinity,
                      color: px.hairline,
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

