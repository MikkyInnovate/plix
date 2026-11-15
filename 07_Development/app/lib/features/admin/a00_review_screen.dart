import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// A00 · Review (Admin Home)
class A00ReviewScreen extends StatelessWidget {
  const A00ReviewScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Review', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: px.surfaceContainerLow,
                borderRadius: BorderRadius.circular(PlixRadius.card),
              ),
              child: Text(
                'Actions are logged with your handle ${session.tagHandle ?? "@admin"}.',
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
            ),
            const SizedBox(height: 16),

            _buildTile(
              title: 'Review queue',
              subtitle: '3 files waiting for approval',
              badge: '3',
              icon: PhosphorIconsRegular.queue,
              onTap: () => context.push('/me/admin/review'),
              px: px,
            ),
            _buildTile(
              title: 'Reports and takedowns',
              subtitle: '1 open report',
              badge: '1',
              icon: PhosphorIconsRegular.flag,
              onTap: () {},
              px: px,
            ),
            _buildTile(
              title: 'Points audit',
              subtitle: 'Fair play ledger check',
              icon: PhosphorIconsRegular.chartLineUp,
              onTap: () {},
              px: px,
            ),
            _buildTile(
              title: 'Catalogue',
              subtitle: 'Not listed universities & subjects',
              icon: PhosphorIconsRegular.folderSimple,
              onTap: () {},
              px: px,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile({
    required String title,
    required String subtitle,
    String? badge,
    required IconData icon,
    required VoidCallback onTap,
    required PlixThemeData px,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PlixRadius.card),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: px.cardBg,
            borderRadius: BorderRadius.circular(PlixRadius.card),
            border: Border.all(color: px.hairline),
          ),
          child: Row(
            children: [
              Icon(icon, color: px.primary, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: px.primary,
                    borderRadius: BorderRadius.circular(PlixRadius.full),
                  ),
                  child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              const SizedBox(width: 6),
              Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// A01 · Review Queue
class A01ReviewQueueScreen extends StatefulWidget {
  const A01ReviewQueueScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<A01ReviewQueueScreen> createState() => _A01ReviewQueueScreenState();
}

class _A01ReviewQueueScreenState extends State<A01ReviewQueueScreen> {
  final List<Map<String, dynamic>> _queue = [
    {
      'id': 'q1',
      'title': 'MTH 101 past questions 2019–2023',
      'by': '@tolu',
      'course': 'MTH 101',
      'uni': 'UNILAG',
      'pages': 18,
      'mb': 2.1,
    },
    {
      'id': 'q2',
      'title': 'CHM 101 practical diagram notes',
      'by': '@kemi',
      'course': 'CHM 101',
      'uni': 'OAU',
      'pages': 14,
      'mb': 2.4,
    },
  ];

  void _action(int index, String outcome) {
    setState(() => _queue.removeAt(index));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Submission $outcome')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Review queue', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: _queue.isEmpty
            ? Center(
                child: Text('All clear! No items waiting.', style: PlixType.titleMedium.copyWith(color: px.inkMuted)),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _queue.length,
                itemBuilder: (context, index) {
                  final item = _queue[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: px.cardBg,
                        borderRadius: BorderRadius.circular(PlixRadius.card),
                        border: Border.all(color: px.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(item['course'] as String, style: TextStyle(fontWeight: FontWeight.bold, color: px.primary)),
                              const Spacer(),
                              Text('by ${item['by']}', style: TextStyle(fontSize: 12, color: px.inkMuted)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(item['title'] as String, style: PlixType.titleSmall.copyWith(fontWeight: FontWeight.bold)),
                          Text('${item['uni']} · ${item['pages']} pages · ${item['mb']} MB', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              ElevatedButton(
                                onPressed: () => _action(index, 'Approved & Published'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: px.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                ),
                                child: const Text('Approve'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => _action(index, 'Sent back for a fix'),
                                child: const Text('Needs fix'),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () => _action(index, 'Rejected'),
                                child: Text('Reject', style: TextStyle(color: Colors.red[700])),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

