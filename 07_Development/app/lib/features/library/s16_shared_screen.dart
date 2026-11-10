import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';
import '../../router/routes.dart';

/// S16 · Library: Shared with me
class S16SharedScreen extends StatelessWidget {
  const S16SharedScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final shared = session.sharedItems;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Shared with me', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            // Requests row
            InkWell(
              onTap: () => context.push(R.s17),
              borderRadius: BorderRadius.circular(PlixRadius.card),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: px.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  border: Border.all(color: px.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.tray, color: px.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Requests',
                        style: PlixType.titleSmall.copyWith(color: px.primary, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: px.primary,
                        borderRadius: BorderRadius.circular(PlixRadius.full),
                      ),
                      child: const Text(
                        '1 new',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Shared Items List
            ...shared.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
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
                      // Sender row
                      Row(
                        children: [
                          PlixTagAvatar(
                            emoji: item.sender.emoji,
                            color: PlixTagColors.byId(item.sender.colorId),
                            handle: item.sender.handle,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.sender.handle,
                            style: PlixType.labelMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          Text(
                            '${item.date.day} Nov',
                            style: PlixType.labelSmall.copyWith(color: px.inkMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Document Title
                      Text(
                        item.title,
                        style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),

                      Text(
                        '${item.pages} pages · ${item.mb} MB',
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                      ),

                      if (item.note != null && item.note!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: px.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(PlixRadius.small),
                          ),
                          child: Text(
                            '“${item.note!}”',
                            style: PlixType.bodySmall.copyWith(color: px.ink, fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Action: Save to my Library
                      ElevatedButton.icon(
                        onPressed: () {
                          session.addDocument(
                            PlixDocument(
                              id: 'shared_${item.id}',
                              title: item.title,
                              pages: item.pages,
                              mb: item.mb,
                              updatedAt: DateTime.now(),
                              sessions: [
                                ClassSession(date: DateTime.now(), pageCount: item.pages),
                              ],
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Saved to your Library!')),
                          );
                        },
                        icon: Icon(PhosphorIconsRegular.downloadSimple, size: 16),
                        label: const Text('Save to my Library'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: px.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

