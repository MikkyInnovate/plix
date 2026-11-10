import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

/// S13 · Edit pages
class S13EditPagesScreen extends StatefulWidget {
  const S13EditPagesScreen({super.key, required this.session, required this.docId});

  final AppSession session;
  final String docId;

  @override
  State<S13EditPagesScreen> createState() => _S13EditPagesScreenState();
}

class _S13EditPagesScreenState extends State<S13EditPagesScreen> {
  final Set<int> _selectedPages = {};

  PlixDocument? _findDoc() {
    try {
      return widget.session.documents.firstWhere((d) => d.id == widget.docId);
    } catch (_) {
      return widget.session.documents.isNotEmpty ? widget.session.documents.first : null;
    }
  }

  void _deleteSelected(PlixDocument doc) {
    if (_selectedPages.isEmpty) return;
    final remaining = (doc.pages - _selectedPages.length).clamp(1, 1000);
    final updated = doc.copyWith(pages: remaining);
    final index = widget.session.documents.indexWhere((d) => d.id == doc.id);
    if (index != -1) {
      widget.session.update((s) {
        s.documents[index] = updated;
      });
    }
    setState(() {
      _selectedPages.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pages updated')),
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

    final totalPages = doc.pages;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.x, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Edit pages', style: PlixType.titleLarge.copyWith(color: px.ink)),
        actions: [
          if (_selectedPages.isNotEmpty)
            IconButton(
              icon: Icon(PhosphorIconsRegular.trash, color: Colors.red),
              tooltip: 'Delete selected',
              onPressed: () => _deleteSelected(doc),
            ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.arrowsClockwise, color: px.ink),
            tooltip: 'Rotate',
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${doc.pages} pages in reading order',
                    style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                  ),
                  if (_selectedPages.isNotEmpty)
                    Text(
                      '${_selectedPages.length} selected',
                      style: PlixType.titleSmall.copyWith(color: px.primary, fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.72,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: totalPages,
                itemBuilder: (context, index) {
                  final pageNum = index + 1;
                  final isSelected = _selectedPages.contains(pageNum);

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedPages.remove(pageNum);
                        } else {
                          _selectedPages.add(pageNum);
                        }
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: px.cardBg,
                        borderRadius: BorderRadius.circular(PlixRadius.small),
                        border: Border.all(
                          color: isSelected ? px.primary : px.lineStrong,
                          width: isSelected ? 2.5 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Stack(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(height: 2, color: px.hairline),
                              const SizedBox(height: 6),
                              Container(height: 2, color: px.hairline),
                              const SizedBox(height: 6),
                              Container(height: 2, color: px.hairline),
                              const Spacer(),
                              Container(
                                alignment: Alignment.bottomRight,
                                child: Text(
                                  '$pageNum',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? px.primary : px.inkMuted,
                                    fontFeatures: PlixType.tabular,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isSelected)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Icon(
                                PhosphorIconsFill.checkCircle,
                                color: px.primary,
                                size: 18,
                              ),
                            ),
                        ],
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
  }
}
