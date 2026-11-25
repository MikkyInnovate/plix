import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/capture_service.dart';
import '../../core/services/pdf_engine.dart';
import '../../core/session.dart';
import 'widgets/capture_state_view.dart';

/// S22 · Import (FR-DOC-04, AC-DOC-04, AC-DOC-04b).
/// System picker → Plix checks the file → the same Save sheet as a scan.
/// Refusals (voice-and-tone §4.3): over 50 MB, damaged, over 300 pages.
/// A password-protected PDF asks for the password once and keeps a copy without it.
class S22ImportScreen extends StatefulWidget {
  const S22ImportScreen({super.key, required this.session, this.targetDocId, this.capture = const CaptureService()});

  final AppSession session;
  final String? targetDocId;
  final CaptureService capture;

  @override
  State<S22ImportScreen> createState() => _S22ImportScreenState();
}

enum _Stage { picking, checking, refused, password }

class _S22ImportScreenState extends State<S22ImportScreen> {
  _Stage _stage = _Stage.picking;
  PdfProblem _problem = PdfProblem.none;
  PlatformFile? _picked;
  int _pickedCount = 0;

  final _passwordController = TextEditingController();
  bool _wrongPassword = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pick());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _stage = _Stage.picking;
      _wrongPassword = false;
      _passwordController.clear();
    });

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', ...CaptureService.imageExtensions],
        allowMultiple: true,
      );
    } catch (e) {
      debugPrint('S22 picker: $e');
    }
    if (!mounted) return;
    final files = (result?.files ?? const <PlatformFile>[]).where((f) => f.path != null).toList();
    if (files.isEmpty) {
      context.pop(); // picker cancelled: back, nothing saved
      return;
    }

    // One PDF, or a set of photos. If a PDF is in the pick, it wins.
    final pdf = files.where((f) => f.extension?.toLowerCase() == 'pdf').firstOrNull;
    _picked = pdf ?? files.first;
    _pickedCount = pdf != null ? 1 : files.length;
    setState(() => _stage = _Stage.checking);

    final ImportCheck check;
    if (pdf != null) {
      check = await widget.capture.importPdf(pdf.path!, name: pdf.name);
    } else {
      final images = files.where((f) => CaptureService.imageExtensions.contains(f.extension?.toLowerCase())).toList();
      check = await widget.capture.importImages(
        [for (final f in images) f.path!],
        name: images.length == 1 ? images.first.name : null,
      );
    }
    _finish(check);
  }

  Future<void> _submitPassword() async {
    final pw = _passwordController.text;
    if (pw.isEmpty || _picked?.path == null) return;
    setState(() => _stage = _Stage.checking);
    final check = await widget.capture.importPdf(_picked!.path!, name: _picked!.name, password: pw);
    if (!mounted) return;
    if (check.problem == PdfProblem.wrongPassword) {
      setState(() {
        _stage = _Stage.password;
        _wrongPassword = true;
      });
      return;
    }
    _finish(check);
  }

  void _finish(ImportCheck check) {
    if (!mounted) return;
    if (check.draft != null) {
      widget.session.pendingCapture = check.draft;
      final target = widget.targetDocId;
      context.pushReplacement(target != null ? '/save?target=$target' : '/save');
      return;
    }
    setState(() {
      _problem = check.problem;
      _stage = check.problem == PdfProblem.passwordProtected || check.problem == PdfProblem.wrongPassword
          ? _Stage.password
          : _Stage.refused;
    });
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.x, color: px.ink),
          tooltip: 'Close',
          onPressed: () => context.pop(),
        ),
        title: Text('Import', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(child: Center(child: SingleChildScrollView(child: _body(px)))),
    );
  }

  Widget _body(PlixThemeData px) {
    switch (_stage) {
      case _Stage.picking:
        return const SizedBox.shrink(); // the system picker is on top
      case _Stage.checking:
        return _checkingRow(px);
      case _Stage.password:
        return CaptureStateView(
          art: 's22-password',
          title: _picked?.name ?? 'This PDF is locked',
          text: 'This PDF has a password. Enter it once and Plix keeps a copy without it.',
          below: TextField(
            controller: _passwordController,
            obscureText: true,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _submitPassword(),
            decoration: InputDecoration(
              labelText: 'Password',
              errorText: _wrongPassword ? 'That password isn’t right. Try again.' : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.field)),
            ),
          ),
          primaryLabel: 'Open',
          onPrimary: _submitPassword,
          secondaryLabel: 'Close',
          onSecondary: () => context.pop(),
        );
      case _Stage.refused:
        final (art, text) = switch (_problem) {
          PdfProblem.tooLarge => ('s22-too-big', 'That file is over 50 MB. Try a smaller one.'),
          PdfProblem.tooManyPages => ('s22-corrupt', 'This PDF has more than 300 pages. A document holds up to 300.'),
          _ => ('s22-corrupt', 'We can’t open that file. Try another.'),
        };
        return CaptureStateView(
          art: art,
          title: _picked?.name ?? 'That file didn’t import',
          text: text,
          primaryLabel: 'Try another',
          primaryIcon: PhosphorIconsRegular.fileArrowDown,
          onPrimary: _pick,
          secondaryLabel: 'Close',
          onSecondary: () => context.pop(),
        );
    }
  }

  Widget _checkingRow(PlixThemeData px) {
    final f = _picked;
    final isPdf = f?.extension?.toLowerCase() == 'pdf';
    final name = isPdf || _pickedCount == 1 ? (f?.name ?? 'File') : '$_pickedCount photos';
    final mb = ((f?.size ?? 0) / (1024 * 1024)).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            label: '$name, checking',
            child: Row(
              children: [
                Icon(isPdf ? PhosphorIconsRegular.filePdf : PhosphorIconsRegular.image, size: 32, color: px.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                      const SizedBox(height: 2),
                      Text('$mb MB · Checking', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: 12),
          Text('Then you pick where the pages go.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        ],
      ),
    );
  }
}
