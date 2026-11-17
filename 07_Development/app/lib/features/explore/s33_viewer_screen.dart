import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/services/material_download_service.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';

/// Parsed presentation slide from PPTX or DOCX study material
class PresentationSlide {
  const PresentationSlide({
    required this.slideNumber,
    required this.title,
    required this.bulletPoints,
  });

  final int slideNumber;
  final String title;
  final List<String> bulletPoints;
}

/// S33 · Document & Study Material Viewer
/// Renders real PDFs natively using PDFView with zoom, swipe, page jumping,
/// and interactive presentation slide deck viewing for PPTX/DOCX materials.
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
  bool _isNativePdfSupported = true;
  String _displayTitle = 'Study Material';
  PDFViewController? _pdfViewController;
  PageController? _presentationPageController;
  List<PresentationSlide> _presentationSlides = [];

  @override
  void initState() {
    super.initState();
    _loadMaterial();
  }

  @override
  void dispose() {
    _presentationPageController?.dispose();
    super.dispose();
  }

  /// Probes if the native PDFView platform view factory ('plugins.endigo.io/pdfview')
  /// is registered in the running native app. When a developer hot-reloads without a full
  /// 'flutter run' rebuild, native plugins are not registered and throw unregistered_view_type.
  Future<bool> _probePdfViewAvailability() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android) {
      try {
        const probeViewId = 888888;
        await SystemChannels.platform_views.invokeMethod<void>(
          'create',
          <String, dynamic>{
            'id': probeViewId,
            'viewType': 'plugins.endigo.io/pdfview',
          },
        );
        try {
          await SystemChannels.platform_views.invokeMethod<void>(
            'dispose',
            <String, dynamic>{'id': probeViewId},
          );
        } catch (_) {}
        return true;
      } on PlatformException catch (e) {
        if (e.code == 'unregistered_view_type' || e.message?.contains('unregistered type') == true) {
          debugPrint('flutter_pdfview is not registered in the running native binary: ${e.message}');
          return false;
        }
        return true;
      } catch (e) {
        debugPrint('Platform probe exception: $e');
        return true;
      }
    }
    return false;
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

  List<PresentationSlide> _extractSlidesFromArchive(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);

      // 1. Check PPTX slides
      final slideFiles = archive.files
          .where((f) => f.name.startsWith('ppt/slides/slide') && f.name.endsWith('.xml'))
          .toList();

      if (slideFiles.isNotEmpty) {
        slideFiles.sort((a, b) {
          final numA = int.tryParse(RegExp(r'slide(\d+)\.xml').firstMatch(a.name)?.group(1) ?? '0') ?? 0;
          final numB = int.tryParse(RegExp(r'slide(\d+)\.xml').firstMatch(b.name)?.group(1) ?? '0') ?? 0;
          return numA.compareTo(numB);
        });

        final slides = <PresentationSlide>[];
        final textRegex = RegExp(r'<a:t[^>]*>(.*?)</a:t>');
        final pRegex = RegExp(r'<a:p[^>]*>.*?</a:p>', dotAll: true);

        for (int i = 0; i < slideFiles.length; i++) {
          final file = slideFiles[i];
          final contentStr = utf8.decode(file.content as List<int>, allowMalformed: true);
          final paragraphs = <String>[];

          for (final pMatch in pRegex.allMatches(contentStr)) {
            final pXml = pMatch.group(0) ?? '';
            final textSegments = textRegex
                .allMatches(pXml)
                .map((m) => m.group(1) ?? '')
                .where((s) => s.trim().isNotEmpty)
                .join(' ');
            if (textSegments.trim().isNotEmpty) {
              paragraphs.add(textSegments.trim());
            }
          }

          String slideTitle = '';
          List<String> bullets = [];
          if (paragraphs.isNotEmpty) {
            slideTitle = paragraphs.first;
            bullets = paragraphs.skip(1).toList();
          } else {
            slideTitle = 'Slide ${i + 1}';
          }

          slides.add(PresentationSlide(
            slideNumber: i + 1,
            title: slideTitle,
            bulletPoints: bullets,
          ));
        }
        return slides;
      }

      // 2. Check DOCX document
      final docFile = archive.files.firstWhere(
        (f) => f.name == 'word/document.xml',
        orElse: () => ArchiveFile('', 0, []),
      );
      if (docFile.content.isNotEmpty) {
        final contentStr = utf8.decode(docFile.content as List<int>, allowMalformed: true);
        final pRegex = RegExp(r'<w:p[^>]*>.*?</w:p>', dotAll: true);
        final textRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');

        final paragraphs = <String>[];
        for (final pMatch in pRegex.allMatches(contentStr)) {
          final pXml = pMatch.group(0) ?? '';
          final textSegments = textRegex
              .allMatches(pXml)
              .map((m) => m.group(1) ?? '')
              .where((s) => s.trim().isNotEmpty)
              .join('');
          if (textSegments.trim().isNotEmpty) {
            paragraphs.add(textSegments.trim());
          }
        }

        final pages = <PresentationSlide>[];
        const perPage = 6;
        for (int i = 0; i < paragraphs.length; i += perPage) {
          final chunk = paragraphs.skip(i).take(perPage).toList();
          pages.add(PresentationSlide(
            slideNumber: pages.length + 1,
            title: chunk.first,
            bulletPoints: chunk.skip(1).toList(),
          ));
        }
        return pages;
      }
    } catch (e) {
      debugPrint('Error parsing presentation archive: $e');
    }
    return [];
  }

  Future<void> _handleFileLoaded(File file) async {
    final isPdf = await _checkIfPdf(file);
    if (isPdf) {
      final nativeAvailable = await _probePdfViewAvailability();
      if (mounted) {
        setState(() {
          _localFile = file;
          _isPdf = true;
          _isNativePdfSupported = nativeAvailable;
          _isLoading = false;
        });
      }
      return;
    }

    // Check if ZIP archive (Office PPTX / DOCX presentation)
    final bytes = await file.readAsBytes();
    if (bytes.length >= 4 &&
        bytes[0] == 0x50 && // P
        bytes[1] == 0x4B && // K
        bytes[2] == 0x03 &&
        bytes[3] == 0x04) {
      final slides = _extractSlidesFromArchive(bytes);
      if (slides.isNotEmpty) {
        if (mounted) {
          setState(() {
            _localFile = file;
            _isPdf = false;
            _presentationSlides = slides;
            _totalPages = slides.length;
            _currentPage = 1;
            _isLoading = false;
          });
        }
        return;
      }
    }

    if (mounted) {
      setState(() {
        _localFile = file;
        _isPdf = false;
        _isLoading = false;
      });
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
      await _handleFileLoaded(existingFile);
      return;
    }

    // 3. Fast-path: check locally cached downloaded files
    final cached = await MaterialDownloadService.getCachedFile(targetId);
    if (cached != null && cached.existsSync() && cached.lengthSync() > 0) {
      await _handleFileLoaded(cached);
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

      await _handleFileLoaded(file);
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

  Future<void> _safeShare() async {
    if (_localFile == null) return;
    try {
      await Share.shareXFiles(
        [XFile(_localFile!.path)],
        text: _displayTitle,
      );
    } catch (e) {
      debugPrint('Share exception: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please perform a full restart (flutter run) to activate sharing.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    final headerText = _isLoading
        ? 'Downloading...'
        : ((_isPdf && _isNativePdfSupported)
            ? 'Page $_currentPage of $_totalPages'
            : (_presentationSlides.isNotEmpty
                ? 'Slide $_currentPage of $_totalPages'
                : _displayTitle));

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
          headerText,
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
            onPressed: _localFile == null ? null : _safeShare,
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
                    ? 'Downloading (${(_progress * 100).toInt()}%)...'
                    : 'Downloading...',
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

    // 1. Genuine PDF with registered native platform view: render natively with PDFView
    if (_isPdf && _isNativePdfSupported) {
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
              _isNativePdfSupported = false;
            });
          }
        },
      );
    }

    // 2. Genuine PDF when native plugin is not yet registered (needs full 'flutter run' restart)
    if (_isPdf && !_isNativePdfSupported) {
      return _buildPdfFallbackViewer(px, dark);
    }

    // 3. Presentation Slide Deck (PPTX/DOCX)
    if (_presentationSlides.isNotEmpty) {
      return _buildPresentationViewer(px, dark);
    }

    // 4. Fallback Document Card
    return _buildNonPdfCard(px, dark);
  }

  List<String> _extractTextLinesFromPdf(File file) {
    try {
      final bytes = file.readAsBytesSync();
      final str = latin1.decode(bytes, allowInvalid: true);
      final lines = <String>[];
      final regex = RegExp(r'\(([^)]{3,160})\)\s*(?:Tj|TJ|T\*)');
      for (final match in regex.allMatches(str)) {
        final text = match.group(1)?.trim();
        if (text != null && text.length > 2 && !text.startsWith('%')) {
          lines.add(text);
          if (lines.length >= 30) break;
        }
      }
      return lines;
    } catch (_) {
      return [];
    }
  }

  Widget _buildPdfFallbackViewer(PlixThemeData px, bool dark) {
    final fileSizeMb = (_localFile!.lengthSync() / (1024 * 1024)).toStringAsFixed(2);
    final textPreview = _extractTextLinesFromPdf(_localFile!);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF242024) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: px.hairline),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: px.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(PhosphorIconsRegular.filePdf, size: 32, color: px.primary),
              ),
              const SizedBox(height: 16),
              Text(
                _displayTitle,
                textAlign: TextAlign.center,
                style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'PDF Document · $fileSizeMb MB · Offline ready',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 18),

              // Full restart hint banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF2C2522) : const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: dark ? const Color(0xFF5D4037) : const Color(0xFFFFE082),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      PhosphorIconsRegular.info,
                      size: 20,
                      color: dark ? const Color(0xFFFFB74D) : const Color(0xFFF57F17),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Full app restart required for in-app PDF rendering',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dark ? const Color(0xFFFFD54F) : const Color(0xFFE65100),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "A new native plugin ('flutter_pdfview') was added. Please stop the app and run 'flutter run' in your terminal so CocoaPods can compile the native iOS view.",
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: dark ? Colors.white70 : const Color(0xFF5D4037),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        setState(() => _isLoading = true);
                        final available = await _probePdfViewAvailability();
                        setState(() {
                          _isNativePdfSupported = available;
                          _isLoading = false;
                        });
                        if (!available && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Native view still requires 'flutter run' restart."),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                      icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 16),
                      label: const Text('Retry Native'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _safeShare,
                      icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 16),
                      label: const Text('Open / Share'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1F1F1F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                      ),
                    ),
                  ),
                ],
              ),

              if (textPreview.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Document Text Preview',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: px.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: px.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in textPreview.take(15))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            line,
                            style: TextStyle(fontSize: 12.5, color: px.ink, height: 1.3),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNonPdfCard(PlixThemeData px, bool dark) {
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
                'Study Document · $fileSizeMb MB',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _safeShare,
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
                label: const Text('Share / Export Document'),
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

  Widget _buildPresentationViewer(PlixThemeData px, bool dark) {
    return Column(
      children: [
        // Slide carousel
        Expanded(
          child: PageView.builder(
            controller: _presentationPageController ??= PageController(),
            itemCount: _presentationSlides.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index + 1);
            },
            itemBuilder: (context, index) {
              final slide = _presentationSlides[index];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xFF242024) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Slide badge & icon
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: px.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Slide ${slide.slideNumber} of ${_presentationSlides.length}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: px.primary,
                                ),
                              ),
                            ),
                            Icon(PhosphorIconsRegular.presentation, size: 20, color: px.inkMuted),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Slide Title
                        Text(
                          slide.title,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: px.ink,
                            letterSpacing: -0.3,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Divider(thickness: 1, height: 1),
                        const SizedBox(height: 16),

                        // Bullet Points
                        if (slide.bulletPoints.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'Lecture Slide Content',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  color: px.inkMuted,
                                ),
                              ),
                            ),
                          )
                        else
                          for (final bullet in slide.bulletPoints)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 7, right: 10),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: px.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      bullet,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        height: 1.45,
                                        color: px.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom Navigation Bar with Previous, Dots, Next
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          color: dark ? const Color(0xFF1F1C1F) : Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretLeft),
                onPressed: _currentPage > 1
                    ? () {
                        _presentationPageController?.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Text(
                'Slide $_currentPage of ${_presentationSlides.length}',
                style: PlixType.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: px.ink,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretRight),
                onPressed: _currentPage < _presentationSlides.length
                    ? () {
                        _presentationPageController?.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
