import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/capture_draft.dart';
import '../../core/services/capture_service.dart';
import '../../core/services/scanner_service.dart';
import '../../core/session.dart';
import 'plix_camera_screen.dart';
import 'widgets/capture_state_view.dart';

/// S20 · Scanner (FR-DOC-01, AC-DOC-01, AC-DOC-01b).
///
/// Since 2026-12-01 (Mikky: "I don't know the zoom while snapping, and when it snaps it looks like a different angle
/// … not exactly what I snapped") S20 is the Plix camera ([PlixCameraScreen]): zoom you can see, and the page kept
/// exactly as framed. The system scanner (VisionKit on iOS, ML Kit on Android), which finds and squares up the page
/// itself, is one toggle away as "Auto edges". Either way the pages go to S21 (with the target fixed when it came
/// from S12 Add pages), where Edit page takes over.
///
/// Plix draws the camera-off state (permission denied) and "no camera" here.
class S20ScannerScreen extends StatefulWidget {
  const S20ScannerScreen({super.key, required this.session, this.targetDocId, this.capture = const CaptureService()});

  final AppSession session;
  final String? targetDocId;
  final CaptureService capture;

  @override
  State<S20ScannerScreen> createState() => _S20ScannerScreenState();
}

class _S20ScannerScreenState extends State<S20ScannerScreen> {
  ScanOutcome? _failure;
  int _attempt = 0;

  void _toSave(String inboxDir, List<String> jpegPaths) {
    widget.session.pendingCapture = CaptureDraft(
      kind: CaptureKind.scan,
      inboxDir: inboxDir,
      pageCount: jpegPaths.length,
      jpegPaths: jpegPaths,
    );
    final target = widget.targetDocId;
    context.pushReplacement(target != null ? '/save?target=$target' : '/save');
  }

  void _retry() => setState(() {
    _failure = null;
    _attempt++; // a fresh camera
  });

  /// iOS asks for the camera once; after a No, only Settings can turn it back on (and iOS restarts the app when it
  /// changes there).
  Future<void> _openSettings() async {
    if (!await launchUrl(Uri.parse('app-settings:'))) _retry();
  }

  void _import() {
    final target = widget.targetDocId;
    context.pushReplacement(target != null ? '/import?target=$target' : '/import');
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final failure = _failure;

    if (failure == null) {
      return PlixCameraScreen(
        key: ValueKey(_attempt),
        onDone: _toSave,
        onClose: () => context.pop(), // "Cancel → back, nothing saved"
        onFailure: (outcome) => setState(() => _failure = outcome),
        onAutoEdges: (limit) => widget.capture.scanner.scan(pageLimit: limit),
      );
    }

    final denied = failure == ScanOutcome.cameraDenied;
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        backgroundColor: px.background,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.x, color: px.ink),
          tooltip: 'Close scanner',
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: CaptureStateView(
              art: denied ? 's20-camera-denied' : 's20-no-scanner',
              title: denied ? 'The camera is off for Plix' : 'Scanning isn’t available on this phone',
              text: denied
                  ? 'Import a PDF instead. Nothing was lost. You can turn the camera on in Settings.'
                  : 'Import a PDF instead.',
              primaryLabel: 'Import',
              primaryIcon: PhosphorIconsRegular.fileArrowDown,
              onPrimary: _import,
              secondaryLabel: denied ? (Platform.isIOS ? 'Open Settings' : 'Try again') : 'Not now',
              onSecondary: denied ? (Platform.isIOS ? _openSettings : _retry) : () => context.pop(),
            ),
          ),
        ),
      ),
    );
  }
}
