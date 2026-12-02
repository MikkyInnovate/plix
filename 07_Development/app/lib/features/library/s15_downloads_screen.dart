import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S15 · Library: Downloads (Offline resources with storage meter)
class S15DownloadsScreen extends StatelessWidget {
  const S15DownloadsScreen({super.key, required this.session});

  final AppSession session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final px = PlixTheme.of(context);
        final downloads = session.downloadedResources;
        final totalMb = downloads.fold<double>(0, (sum, r) => sum + r.mb);

        return Scaffold(
          backgroundColor: px.ground,
          appBar: AppBar(
            backgroundColor: px.ground,
            elevation: 0,
            leading: IconButton(
              icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
              onPressed: () => context.pop(),
            ),
            title: Text('Downloads', style: PlixType.titleLarge.copyWith(color: px.ink)),
          ),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Storage meter banner
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${downloads.length} files saved offline',
                              style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${totalMb.toStringAsFixed(1)} MB used',
                              style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (totalMb / 100).clamp(0.05, 1.0),
                            backgroundColor: px.surfaceContainerLow,
                            valueColor: AlwaysStoppedAnimation<Color>(px.primary),
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Expanded(
                  child: downloads.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(PhosphorIconsRegular.downloadSimple, size: 64, color: px.inkMuted),
                                const SizedBox(height: 16),
                                Text('No downloads yet', style: PlixType.titleMedium.copyWith(color: px.ink)),
                                const SizedBox(height: 6),
                                Text(
                                  'Downloaded notes remain fully readable even without an internet connection.',
                                  textAlign: TextAlign.center,
                                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, PlixNavDock.listBottomPad(context, scan: true)),
                          itemCount: downloads.length,
                          itemBuilder: (context, index) {
                            final res = downloads[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                onTap: () => context.push('/viewer/resource/${res.id}'),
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
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: px.surfaceContainerLow,
                                          borderRadius: BorderRadius.circular(PlixRadius.small),
                                        ),
                                        child: Icon(PhosphorIconsRegular.filePdf, color: px.primary),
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
                                              '${res.formattedSize} · ${res.pages} ${res.pages == 1 ? "page" : "pages"} · Offline ready',
                                              style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(PhosphorIconsRegular.trash, color: px.inkMuted),
                                        onPressed: () => session.toggleDownloadResource(res),
                                        tooltip: 'Delete download',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
