import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/material_download_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

/// S33 · Document & Study Material Viewer
/// Renders real PDFs natively using PDFView with zoom, swipe, page jumping,
/// and sharing. Supports documents downloaded from R2 or stored locally.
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
  int _totalPages = 1;
  bool _isLoading = true;
  double _progress = 0.0;
  String? _error;
  File? _localFile;
  bool _isPdf = true;
  String _displayTitle = 'Study Material';
  PDFViewController? _pdfViewController;

  @override
  void initState() {
    super.initState();
    _loadMaterial();
  }

  Future<bool> _checkIfPdf(File file) async {
    try {
      final headerBytes = await file.openRead(0, 4).first;
      return headerBytes.length >= 4 &&
          headerBytes[0] == 0x25 && // %
          headerBytes[1] == 0x50 && // P
          headerBytes[2] == 0x44 && // D
          headerBytes[3] == 0x46;   // F
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadMaterial() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // 1. Resolve title and known local file
    final targetId = widget.id;
    File? existingFile;

    if (widget.kind == 'doc') {
      try {
        final doc = widget.session.documents.firstWhere((d) => d.id == targetId);
        _displayTitle = doc.title;
        if (doc.pageImages.isNotEmpty) {
          final candidate = File(doc.pageImages.first);
          if (candidate.existsSync() && candidate.lengthSync() > 0) {
            existingFile = candidate;
          }
        }
      } catch (_) {}
    } else {
      try {
        final res = widget.session.downloadedResources.firstWhere(
          (r) => r.id == targetId,
          orElse: () => widget.session.savedResources.firstWhere(
            (r) => r.id == targetId,
            orElse: () => PlixResource(
              id: targetId,
              title: 'Study Material',
              type: 'Lecture notes',
              university: '',
              mb: 0,
              pages: 1,
              by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
            ),
          ),
        );
        _displayTitle = res.title;
      } catch (_) {}
    }

    // 2. Fast-path: use known local file if available
    if (existingFile != null) {
      final isPdf = await _checkIfPdf(existingFile);
      if (mounted) {
        setState(() {
          _localFile = existingFile;
          _isPdf = isPdf;
          _isLoading = false;
        });
      }
      return;
    }

    // 3. Fast-path: check locally cached downloaded files
    final cached = await MaterialDownloadService.getCachedFile(targetId);
    if (cached != null && cached.existsSync() && cached.lengthSync() > 0) {
      final isPdf = await _checkIfPdf(cached);
      if (mounted) {
        setState(() {
          _localFile = cached;
          _isPdf = isPdf;
          _isLoading = false;
        });
      }
      return;
    }

    // 4. Download from Cloudflare R2 via Supabase RPC
    try {
      final file = await MaterialDownloadService.downloadMaterial(
        targetId,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );

      if (file == null || !file.existsSync() || file.lengthSync() == 0) {
        throw Exception('The requested study material could not be downloaded.');
      }

      final isPdf = await _checkIfPdf(file);

      if (mounted) {
        setState(() {
          _localFile = file;
          _isPdf = isPdf;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading material in S33: $e');
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _isLoading = false;
        });
      }
    }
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
          _isLoading
              ? 'Loading material...'
              : (_isPdf
                  ? 'Page $_currentPage of $_totalPages'
                  : _displayTitle),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlixType.titleMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular),
        ),
        actions: [
          if (_isPdf && !_isLoading && _localFile != null)
            IconButton(
              icon: Icon(PhosphorIconsRegular.magnifyingGlassPlus, color: px.ink),
              onPressed: () {
                _pdfViewController?.setPage(_currentPage > 1 ? _currentPage - 1 : 0);
              },
            ),
          IconButton(
            icon: Icon(PhosphorIconsRegular.shareNetwork, color: px.ink),
            onPressed: _localFile == null
                ? null
                : () {
                    Share.shareXFiles(
                      [XFile(_localFile!.path)],
                      text: _displayTitle,
                    );
                  },
          ),
        ],
      ),
      body: _buildBody(px, dark),
    );
  }

  Widget _buildBody(PlixThemeData px, bool dark) {
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  value: _progress > 0 ? _progress : null,
                  color: px.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _displayTitle,
                textAlign: TextAlign.center,
                style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _progress > 0
                    ? 'Downloading from Plix Library (${(_progress * 100).toInt()}%)...'
                    : 'Connecting to Cloudflare R2...',
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsRegular.warningCircle, size: 48, color: px.error),
              const SizedBox(height: 14),
              Text(
                'Could not load material',
                style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _loadMaterial,
                icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
                label: const Text('Try again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_localFile == null) {
      return const SizedBox.shrink();
    }

    // 1. Genuine PDF: render natively with PDFView
    if (_isPdf) {
      return PDFView(
        filePath: _localFile!.path,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
        pageSnap: false,
        defaultPage: 0,
        fitPolicy: FitPolicy.BOTH,
        preventLinkNavigation: false,
        onRender: (pages) {
          if (mounted) {
            setState(() {
              _totalPages = pages ?? 1;
            });
          }
        },
        onPageChanged: (page, total) {
          if (mounted) {
            setState(() {
              _currentPage = (page ?? 0) + 1;
              if (total != null && total > 0) _totalPages = total;
            });
          }
        },
        onViewCreated: (controller) {
          _pdfViewController = controller;
        },
        onError: (err) {
          debugPrint('PDFView render error: $err');
          if (mounted) {
            setState(() {
              _isPdf = false;
            });
          }
        },
      );
    }

    // 2. Non-PDF office document (e.g. PPTX / DOCX): provide clear document viewer & native opener
    final fileSizeMb = (_localFile!.lengthSync() / (1024 * 1024)).toStringAsFixed(2);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF242024) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: px.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(PhosphorIconsRegular.fileDoc, size: 32, color: px.primary),
              ),
              const SizedBox(height: 18),
              Text(
                _displayTitle,
                textAlign: TextAlign.center,
                style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Office Presentation / Document · $fileSizeMb MB',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  Share.shareXFiles(
                    [XFile(_localFile!.path)],
                    text: _displayTitle,
                  );
                },
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
                label: const Text('Open in Document Reader / Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F1F1F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
