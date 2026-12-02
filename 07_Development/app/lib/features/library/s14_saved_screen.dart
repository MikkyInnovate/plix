import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S14 · Library: Saved resources
class S14SavedScreen extends StatelessWidget {
  const S14SavedScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final saved = session.savedResources;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Saved', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        bottom: false,
        child: saved.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIconsRegular.bookmarkSimple, size: 64, color: px.inkMuted),
                      const SizedBox(height: 16),
                      Text('No saved resources yet', style: PlixType.titleMedium.copyWith(color: px.ink)),
                      const SizedBox(height: 6),
                      Text(
                        'Tap the Save button on any course file in Explore to keep it handy here.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 8, 16, PlixNavDock.listBottomPad(context, scan: true)),
                itemCount: saved.length,
                itemBuilder: (context, index) {
                  final res = saved[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => context.push('/explore/r/${res.id}'),
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: px.cardBg,
                          borderRadius: BorderRadius.circular(PlixRadius.card),
                          border: Border.all(color: px.hairline),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: px.primaryContainer,
                                borderRadius: BorderRadius.circular(PlixRadius.small),
                              ),
                              child: Icon(PhosphorIconsFill.bookmarkSimple, color: px.primary),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    res.title,
                                    style: PlixType.titleSmall.copyWith(
                                      color: px.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${res.type} · ${res.university} · ${res.pages} pages',
                                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(PhosphorIconsFill.bookmarkSimple, color: px.primary),
                              onPressed: () => session.toggleSaveResource(res),
                              tooltip: 'Remove from saved',
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
