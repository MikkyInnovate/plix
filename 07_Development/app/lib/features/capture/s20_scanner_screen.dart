import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/capture_service.dart';
import '../../core/services/scanner_service.dart';
import '../../core/session.dart';
import 'widgets/capture_state_view.dart';

/// S20 · Scanner (FR-DOC-01, AC-DOC-01, AC-DOC-01b).
/// The scanner is system UI (ML Kit on Android, VisionKit on iOS); Plix doesn't
/// draw it. This route opens it at once and only shows Plix's own parts:
/// the camera-off state (fallback scanner, permission denied) and "no scanner".
/// A scan goes to S21 (with the target fixed when it came from S12 Add pages).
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    setState(() => _failure = null);
    final (outcome, draft) = await widget.capture.scan();
    if (!mounted) return;
    switch (outcome) {
      case ScanOutcome.scanned:
        widget.session.pendingCapture = draft;
        final target = widget.targetDocId;
        context.pushReplacement(target != null ? '/save?target=$target' : '/save');
      case ScanOutcome.cancelled:
        context.pop(); // "Cancel → back, nothing saved"
      case ScanOutcome.cameraDenied:
      case ScanOutcome.unavailable:
        setState(() => _failure = outcome);
    }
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
      // Behind the system scanner while it opens and closes.
      return const Scaffold(
        backgroundColor: PlixPalette.grey900,
        body: Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)),
      );
    }

    final denied = failure == ScanOutcome.cameraDenied;
    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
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
              secondaryLabel: denied ? 'Try again' : 'Not now',
              onSecondary: denied ? _scan : () => context.pop(),
            ),
          ),
        ),
      ),
    );
  }
}
