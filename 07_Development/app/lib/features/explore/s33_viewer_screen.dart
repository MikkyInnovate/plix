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
import '../../core/services/pdf_document_parser.dart';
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
/// Renders real study materials:
/// - Real PDF content (pages, titles, paragraphs, diagrams) parsed cleanly in pure Dart
/// - Real presentation slide deck (PPTX/DOCX) with slides, titles, and bullet points
/// - Optional native PDFKit viewer when compiled with 'flutter run'
class S33ViewerScreen extends StatefulWidget {
  const S33ViewerScreen({
    super.key,
    required this.session,
    required this.kind,
    required this.id,
    this.initialPage = 1,
  });

  final AppSession session;
  final String kind; // 'doc' or 'resource'
  final String id;
  final int initialPage;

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
  bool _useNativePdf = false;
  String _displayTitle = 'Study Material';
  PageController? _pageController;
  List<PresentationSlide> _presentationSlides = [];
  List<PdfPageContent> _pdfPages = [];

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: widget.initialPage > 0 ? widget.initialPage - 1 : 0);
    _loadMaterial();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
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
      final parsedPages = await PdfDocumentParser.parseFile(file);
      if (mounted) {
        setState(() {
          _localFile = file;
          _isPdf = true;
          _pdfPages = parsedPages;
          _totalPages = parsedPages.isNotEmpty ? parsedPages.length : 1;
          _currentPage = widget.initialPage.clamp(1, _totalPages);
          _isLoading = false;
        });
        if (_currentPage > 1 && _pageController?.hasClients == true) {
          _pageController?.jumpToPage(_currentPage - 1);
        }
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
            _currentPage = widget.initialPage.clamp(1, _totalPages);
            _isLoading = false;
          });
          if (_currentPage > 1 && _pageController?.hasClients == true) {
            _pageController?.jumpToPage(_currentPage - 1);
          }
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

    // 1. Fast-path: use known local file if available
    if (existingFile != null) {
      await _handleFileLoaded(existingFile);
      return;
    }

    // 2. If this is a local notebook document, render directly without remote cache check
    if (widget.kind == 'doc') {
      try {
        final doc = widget.session.documents.firstWhere((d) => d.id == targetId);
        _totalPages = doc.pages > 0 ? doc.pages : 1;
      } catch (_) {}
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPdf = false;
        });
      }
      return;
    }

    // 3. Fast-path: check locally cached downloaded files (for Explore resources)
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
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sharing requires restarting the app (flutter run).'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('Share exception: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open share: $e'),
            duration: const Duration(seconds: 3),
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
        : ((_isPdf || _presentationSlides.isNotEmpty)
            ? 'Page $_currentPage of $_totalPages'
            : _displayTitle);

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
            _buildModeSwitcher(px, dark),
          IconButton(
            icon: Icon(PhosphorIconsRegular.shareNetwork, color: px.ink),
            tooltip: 'Share document',
            onPressed: _localFile == null ? null : _safeShare,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildBody(px, dark),
    );
  }

  Widget _buildModeSwitcher(PlixThemeData px, bool dark) {
    return Container(
      height: 32,
      margin: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2C282C) : const Color(0xFFEBE7EB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () {
              if (!_useNativePdf) setState(() => _useNativePdf = true);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _useNativePdf
                    ? (dark ? const Color(0xFF453F45) : Colors.white)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: _useNativePdf
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 1))]
                    : null,
              ),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.filePdf, size: 14, color: _useNativePdf ? px.primary : px.inkMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Original PDF',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: _useNativePdf ? FontWeight.w700 : FontWeight.w500,
                      color: _useNativePdf ? px.ink : px.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              if (_useNativePdf) setState(() => _useNativePdf = false);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: !_useNativePdf
                    ? (dark ? const Color(0xFF453F45) : Colors.white)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: !_useNativePdf
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 1))]
                    : null,
              ),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.textT, size: 14, color: !_useNativePdf ? px.primary : px.inkMuted),
                  const SizedBox(width: 4),
                  Text(
                    'Study Notes',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: !_useNativePdf ? FontWeight.w700 : FontWeight.w500,
                      color: !_useNativePdf ? px.ink : px.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
      if (widget.kind == 'doc') {
        return _buildNotebookDocViewer(px, dark);
      }
      return const SizedBox.shrink();
    }

    // 1. Native PDFKit view if explicitly chosen by user
    if (_isPdf && _useNativePdf) {
      return PDFView(
        filePath: _localFile!.path,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
        pageSnap: false,
        defaultPage: _currentPage > 0 ? _currentPage - 1 : 0,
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
        onError: (err) {
          debugPrint('PDFView native error: $err');
          if (mounted) {
            setState(() {
              _useNativePdf = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Switched to in-app Reader view.'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      );
    }

    // 2. High-fidelity Pure-Dart PDF Document Reader (Default, Stable, Real Content)
    if (_isPdf && _pdfPages.isNotEmpty) {
      return _buildPdfReaderViewer(px, dark);
    }

    // 3. Presentation Slide Deck (PPTX/DOCX)
    if (_presentationSlides.isNotEmpty) {
      return _buildPresentationViewer(px, dark);
    }

    // 4. Fallback Document Info Card
    return _buildNonPdfCard(px, dark);
  }

  /// Interactive, zoomable, pure-Dart PDF Page Reader displaying real content
  Widget _buildPdfReaderViewer(PlixThemeData px, bool dark) {
    return Column(
      children: [
        // Page view with horizontal swipe
        Expanded(
          child: PageView.builder(
            controller: _pageController ??= PageController(),
            itemCount: _pdfPages.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index + 1);
            },
            itemBuilder: (context, index) {
              final page = _pdfPages[index];
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 3.5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: dark ? const Color(0xFF242024) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: px.hairline),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Page number indicator badge & Switch to original PDF pill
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
                                  'Page ${page.pageNumber} of ${_pdfPages.length}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: px.primary,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _useNativePdf = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: px.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: px.primary.withValues(alpha: 0.2)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(PhosphorIconsRegular.filePdf, size: 14, color: px.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'View original slide',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: px.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Embedded image if available
                          if (page.imageBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                page.imageBytes!,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Title / First Heading
                          if (page.title.isNotEmpty)
                            Text(
                              page.title,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: px.ink,
                                letterSpacing: -0.3,
                                height: 1.35,
                              ),
                            ),

                          if (page.title.isNotEmpty && page.paragraphs.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(thickness: 0.8, height: 1),
                            const SizedBox(height: 14),
                          ],

                          // Paragraphs
                          if (page.paragraphs.isEmpty && page.imageBytes == null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 36),
                              child: Center(
                                child: Text(
                                  'Page ${page.pageNumber}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontStyle: FontStyle.italic,
                                    color: px.inkMuted,
                                  ),
                                ),
                              ),
                            )
                          else
                            for (final p in page.paragraphs)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 8, right: 10),
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: px.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        p,
                                        style: TextStyle(
                                          fontSize: 15,
                                          height: 1.55,
                                          color: px.ink,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.1,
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
                ),
              );
            },
          ),
        ),

        // Bottom Page Jumping & Navigation Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1F1C1F) : Colors.white,
            border: Border(top: BorderSide(color: px.hairline)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretLeft),
                color: px.ink,
                onPressed: _currentPage > 1
                    ? () {
                        _pageController?.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Text(
                'Page $_currentPage of $_totalPages',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: px.ink,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretRight),
                color: px.ink,
                onPressed: _currentPage < _totalPages
                    ? () {
                        _pageController?.nextPage(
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

  Widget _buildPresentationViewer(PlixThemeData px, bool dark) {
    return Column(
      children: [
        // Slide carousel
        Expanded(
          child: PageView.builder(
            controller: _pageController ??= PageController(),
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
                    border: Border.all(color: px.hairline),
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
                                    color: px.primary),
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

        // Bottom Navigation Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1F1C1F) : Colors.white,
            border: Border(top: BorderSide(color: px.hairline)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretLeft),
                color: px.ink,
                onPressed: _currentPage > 1
                    ? () {
                        _pageController?.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Text(
                'Slide $_currentPage of $_totalPages',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: px.ink,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretRight),
                color: px.ink,
                onPressed: _currentPage < _totalPages
                    ? () {
                        _pageController?.nextPage(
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
                'Document · $fileSizeMb MB · Offline ready',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _safeShare,
                icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
                label: const Text('Open in Document Reader / Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F1F1F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotebookDocViewer(PlixThemeData px, bool dark) {
    PlixDocument? doc;
    try {
      doc = widget.session.documents.firstWhere((d) => d.id == widget.id);
    } catch (_) {}

    final pagesCount = doc?.pages ?? _totalPages;
    final courseCode = doc?.courseCode ?? 'NOTE';

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _pageController ??= PageController(initialPage: _currentPage > 0 ? _currentPage - 1 : 0),
            itemCount: pagesCount,
            onPageChanged: (idx) {
              setState(() => _currentPage = idx + 1);
            },
            itemBuilder: (context, index) {
              final pageNum = index + 1;
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E5E8), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Red margin line on left
                      Positioned(
                        left: 36,
                        top: 0,
                        bottom: 0,
                        child: Container(width: 1.5, color: const Color(0xFFF28B82)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(48, 24, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  courseCode,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E1E1E),
                                  ),
                                ),
                                Text(
                                  'Page $pageNum of $pagesCount',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _displayTitle,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E1E1E),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                            // Ruled lines simulating handwritten notes
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final numLines = (constraints.maxHeight / 26).floor();
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (int i = 0; i < numLines; i++) ...[
                                        const SizedBox(height: 20),
                                        Container(
                                          height: 0.7,
                                          color: const Color(0xFFDDE6F5),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom Page Selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1F1C1F) : Colors.white,
            border: Border(top: BorderSide(color: px.hairline)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretLeft),
                color: px.ink,
                onPressed: _currentPage > 1
                    ? () {
                        _pageController?.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
              ),
              Text(
                'Page $_currentPage of $pagesCount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: px.ink,
                  fontFeatures: PlixType.tabular,
                ),
              ),
              IconButton(
                icon: const Icon(PhosphorIconsRegular.caretRight),
                color: px.ink,
                onPressed: _currentPage < pagesCount
                    ? () {
                        _pageController?.nextPage(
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
