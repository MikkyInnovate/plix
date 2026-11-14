import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S20 · Scanner Screen (Stand-in · the ML Kit scanner is system UI)
/// Strictly matches prototype proto.js / proto.css lines 105-121
class S20ScannerScreen extends StatefulWidget {
  const S20ScannerScreen({super.key, required this.session, this.targetDocId});

  final AppSession session;
  final String? targetDocId;

  @override
  State<S20ScannerScreen> createState() => _S20ScannerScreenState();
}

class _S20ScannerScreenState extends State<S20ScannerScreen> {
  bool _isSnap = false;
  final int _pageCount = 4;

  Future<void> _handleCapture() async {
    setState(() => _isSnap = true);
    await Future.delayed(const Duration(milliseconds: 140));
    if (!mounted) return;
    setState(() => _isSnap = false);

    if (widget.targetDocId != null) {
      widget.session.addPagesToDocument(widget.targetDocId!, _pageCount);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added $_pageCount pages to notebook!')),
      );
    } else {
      context.pop();
      context.push('/save?pages=$_pageCount');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final pageCardWidth = screenWidth * 0.62;

    return Scaffold(
      backgroundColor: PlixPalette.grey900,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // Top Bar: Stand-in Label Chip + Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIconsRegular.info,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Stand-in · the ML Kit scanner is system UI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 24),
                    onPressed: () => context.pop(),
                    tooltip: 'Close scanner',
                  ),
                ],
              ),

              // Viewport: A4 card + hint
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: _isSnap ? 0.97 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeInOut,
                      child: Container(
                        width: pageCardWidth,
                        height: pageCardWidth * 1.414,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            const BoxShadow(
                              color: Colors.white,
                              spreadRadius: 2,
                            ),
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.18),
                              spreadRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'The real scanner finds the page edges, captures and crops.\nHere, one tap stands in for it.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Actions: Capture Button + Cancel Button
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _handleCapture,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PlixPalette.orchid500,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(PhosphorIconsRegular.cornersOut, size: 20, color: Colors.white),
                          const SizedBox(width: 8),
                          Text(
                            'Capture $_pageCount ${_pageCount == 1 ? "page" : "pages"}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => context.pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
