import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/session.dart';

/// S20 · Scanner Screen
/// Supports both camera scanning simulation and real capture
class S20ScannerScreen extends StatefulWidget {
  const S20ScannerScreen({super.key, required this.session, this.targetDocId});

  final AppSession session;
  final String? targetDocId;

  @override
  State<S20ScannerScreen> createState() => _S20ScannerScreenState();
}

class _S20ScannerScreenState extends State<S20ScannerScreen> {
  int _scannedPages = 0;
  bool _shutterActive = false;

  void _capturePage() {
    setState(() {
      _shutterActive = true;
      _scannedPages++;
    });
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _shutterActive = false);
    });
  }

  void _onDone() {
    if (_scannedPages == 0) _scannedPages = 1;

    if (widget.targetDocId != null) {
      // Adding pages directly to target document
      widget.session.addPagesToDocument(widget.targetDocId!, _scannedPages);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added $_scannedPages pages to notebook!')),
      );
    } else {
      // Open S21 Save Sheet
      context.pop();
      context.push('/save?pages=$_scannedPages');
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetDoc = widget.targetDocId != null
        ? widget.session.documents.firstWhere(
            (d) => d.id == widget.targetDocId,
            orElse: () => widget.session.documents.first,
          )
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Camera viewfinder simulation
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIconsRegular.fileText, color: Colors.white.withValues(alpha: 0.5), size: 64),
                      const SizedBox(height: 12),
                      Text(
                        'Point at notebook page',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 16),
                      ),
                      if (targetDoc != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Adding to ${targetDoc.title}',
                          style: const TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Shutter white flash feedback
            if (_shutterActive)
              Container(color: Colors.white.withValues(alpha: 0.7)),

            // Top Bar
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 28),
                    onPressed: () => context.pop(),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$_scannedPages ${ _scannedPages == 1 ? "page" : "pages" }',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.lightning, color: Colors.white, size: 24),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // Bottom Controls
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Import PDF shortcut
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.fileArrowUp, color: Colors.white, size: 28),
                    tooltip: 'Import PDF',
                    onPressed: () {
                      context.pop();
                      context.push(widget.targetDocId != null ? '/import?target=${widget.targetDocId}' : '/import');
                    },
                  ),

                  // Shutter button
                  GestureDetector(
                    onTap: _capturePage,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  // Done button
                  TextButton(
                    onPressed: _onDone,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text('Done', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
