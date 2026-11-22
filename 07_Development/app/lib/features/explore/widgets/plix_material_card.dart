import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../data/models/models.dart';
import 'plix_document_thumbnail.dart';

/// Horizontal material item card used in Explore (Images 1, 2, 3) and Search (Image 5).
class PlixMaterialCard extends StatelessWidget {
  const PlixMaterialCard({
    super.key,
    required this.resource,
    required this.onTap,
  });

  final PlixResource resource;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final isPastQuestion = resource.type.toLowerCase().contains('question') ||
        resource.type.toLowerCase().contains('past');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: px.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: px.line.withValues(alpha: 0.5), width: 0.5),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Page thumbnail on the left
                PlixDocumentThumbnail(type: resource.type),
                const SizedBox(width: 14),

                // Right column details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Document Title
                      Text(
                        resource.title,
                        style: PlixType.titleSmall.copyWith(
                          color: px.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),

                      // Format & pages
                      Row(
                        children: [
                          Icon(
                            isPastQuestion
                                ? PhosphorIconsRegular.question
                                : PhosphorIconsRegular.fileText,
                            size: 15,
                            color: px.inkMuted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${resource.formattedType} · ${resource.pages} ${resource.pages == 1 ? "page" : "pages"}',
                            style: PlixType.bodySmall.copyWith(
                              color: px.inkMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Author Tag Sticker badge
                      _buildAuthorSticker(resource.by, px),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAuthorSticker(PlixProfile by, PlixThemeData px) {
    final color = PlixTagColors.byId(by.colorId);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.rim, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(by.emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            by.handle,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color.ink,
            ),
          ),
        ],
      ),
    );
  }
}

