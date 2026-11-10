import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

/// S12 · Document View (Album B header, Newest class first)
class S12DocumentScreen extends StatefulWidget {
  const S12DocumentScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S12DocumentScreen> createState() => _S12DocumentScreenState();
}

class _S12DocumentScreenState extends State<S12DocumentScreen> {
  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {
      return widget.session.documents.isNotEmpty ? widget.session.documents.first : null;
    }
  }

  void _showAddPagesSheet(PlixDocument doc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add pages to ${doc.title}',
                style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Icon(PhosphorIconsRegular.scan, color: Theme.of(context).primaryColor),
                title: const Text('Scan with camera'),
                subtitle: const Text('Add pages from today’s class'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/scan?target=${doc.id}');
                },
              ),
              ListTile(
                leading: Icon(PhosphorIconsRegular.fileArrowUp, color: Theme.of(context).primaryColor),
                title: const Text('Import PDF or photos'),
                subtitle: const Text('Select files from device'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/import?target=${doc.id}');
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
    final doc = _findDoc();

    if (doc == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: const Center(child: Text('Document not found')),
      );
    }

    final sessions = doc.sessions;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(PhosphorIconsRegular.pencilSimple, color: px.ink),
            tooltip: 'Edit pages',
            onPressed: () => context.push('/edit-pages/${doc.id}'),
          ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.dotsThreeVertical, color: px.ink),
            tooltip: 'More',
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Course Code & Document Title
              if (doc.courseCode.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: px.primaryContainer,
                    borderRadius: BorderRadius.circular(PlixRadius.small),
                  ),
                  child: Text(
                    doc.courseCode,
                    style: PlixType.labelSmall.copyWith(
                      color: px.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 8),

              Text(
                doc.title,
                style: PlixType.headlineMedium.copyWith(
                  color: px.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),

              // Facts Row: pages · MB · classes
              Text(
                '${doc.pages} pages · ${doc.mb} MB · ${sessions.length} ${sessions.length == 1 ? 'class' : 'classes'}',
                style: PlixType.bodyMedium.copyWith(
                  color: px.inkMuted,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              const SizedBox(height: 18),

              // Action Buttons Row: Add pages, Publish, Send
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showAddPagesSheet(doc),
                      icon: Icon(PhosphorIconsRegular.filePlus, size: 18),
                      label: const Text('Add pages'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: px.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/publish/${doc.id}'),
                      icon: Icon(PhosphorIconsRegular.arrowSquareOut, size: 18),
                      label: const Text('Publish'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: () => context.push('/send?doc=${doc.id}'),
                    icon: Icon(PhosphorIconsRegular.paperPlaneTilt, size: 18, color: px.ink),
                    tooltip: 'Send to classmate',
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Class Sessions list (Newest class first)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Class sessions',
                    style: PlixType.titleMedium.copyWith(
                      color: px.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => context.push('/edit-pages/${doc.id}'),
                    icon: Icon(PhosphorIconsRegular.arrowsClockwise, size: 16),
                    label: const Text('Edit pages'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Sessions list
              ...sessions.map((session) {
                final dateStr = '${session.date.day} ${_monthName(session.date.month)}';
                final timeStr = '${session.date.hour}:${session.date.minute.toString().padLeft(2, '0')}';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Session Divider
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: px.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$dateStr $timeStr · ${session.pageCount} ${session.pageCount == 1 ? 'page' : 'pages'}',
                        style: PlixType.labelSmall.copyWith(
                          color: px.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    // Page Thumbnails in this session
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: session.pageCount,
                      itemBuilder: (context, pIndex) {
                        return GestureDetector(
                          onTap: () => context.push('/viewer/doc/${doc.id}'),
                          child: Container(
                            decoration: BoxDecoration(
                              color: px.cardBg,
                              borderRadius: BorderRadius.circular(PlixRadius.small),
                              border: Border.all(color: px.lineStrong),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Page paper content simulation
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(height: 2, color: px.hairline),
                                      const SizedBox(height: 5),
                                      Container(height: 2, color: px.hairline),
                                      const SizedBox(height: 5),
                                      Container(height: 2, color: px.hairline),
                                      const SizedBox(height: 5),
                                      Container(height: 2, width: 30, color: px.hairline),
                                    ],
                                  ),
                                ),
                                Container(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    'p. ${pIndex + 1}',
                                    style: TextStyle(fontSize: 10, color: px.inkMuted, fontFeatures: PlixType.tabular),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}
