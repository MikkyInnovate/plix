import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/capture_service.dart';
import '../../core/services/document_converter.dart';
import '../../core/services/document_files.dart';
import '../../core/services/drive_link.dart';
import '../../core/services/pdf_engine.dart';
import '../../core/session.dart';
import '../../ui/plix_state.dart';
import '../../ui/download_logo.dart';
import 'drive_import_screen.dart';
import 'widgets/capture_state_view.dart';
import '../../ui/plix_sheet_frame.dart';

/// S22 · Import (FR-DOC-04, AC-DOC-04, AC-DOC-04b).
/// System picker → Plix checks the file → the same Save sheet as a scan.
/// Refusals (voice-and-tone §4.3): over 50 MB, damaged, over 300 pages.
/// On iOS, Word, PowerPoint, Excel, Keynote, Pages, Numbers, RTF, text, HTML and CSV files are converted to a PDF on the
/// phone first (DocumentConverter, "Converting your slides…"), then go on as an ordinary PDF. Android: PDFs and photos.
/// A password-protected PDF asks for the password once and keeps a copy without it.
/// Opens on the chooser (Mikky, 2026-12-01: "when they click Import it shows PDF or a link instead"; "add icons and
/// make it neat"): a lede, then "From your Files" (the system picker; closing it comes back here) and "From Google
/// Drive", which opens in place to the link field.
class S22ImportScreen extends StatefulWidget {
  const S22ImportScreen({super.key, required this.session, this.targetDocId, this.capture = const CaptureService()});

  final AppSession session;
  final String? targetDocId;
  final CaptureService capture;

  @override
  State<S22ImportScreen> createState() => _S22ImportScreenState();
}

enum _Stage { choose, checking, refused, password }

class _S22ImportScreenState extends State<S22ImportScreen> {
  _Stage _stage = _Stage.choose;
  bool _picking = false; // the system picker is open: a second tap does nothing
  PdfProblem _problem = PdfProblem.none;
  PlatformFile? _picked;
  int _pickedCount = 0;

  /// Set while a picked document is being converted to a PDF (the logo fills, "Converting your slides…").
  ConvertKind? _converting;

  /// Set when the last refusal was a failed conversion.
  ConvertProblem? _convertProblem;

  final _passwordController = TextEditingController();
  bool _wrongPassword = false;

  /// "Paste a Drive link" (2026-12-01), shown when the Files picker is closed without a pick.
  final _driveController = TextEditingController();
  final _driveFocus = FocusNode();
  String? _driveError;

  /// The "From Google Drive" option, opened in place to show the link field.
  bool _driveOpen = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _driveController.dispose();
    _driveFocus.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_picking) return;
    _picking = true;
    setState(() {
      _stage = _Stage.choose; // the chooser stays behind the system picker
      _wrongPassword = false;
      _convertProblem = null;
      _converting = null;
      _passwordController.clear();
    });

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          ...CaptureService.imageExtensions,
          if (widget.capture.converter.available) ...DocumentConverter.extensions,
        ],
        allowMultiple: true,
      );
    } catch (e) {
      debugPrint('S22 picker: $e');
    }
    _picking = false;
    if (!mounted) return;
    final files = (result?.files ?? const <PlatformFile>[]).where((f) => f.path != null).toList();
    if (files.isEmpty) {
      // picker cancelled: nothing saved, back on the chooser
      return;
    }

    // One PDF, or one document (converted to a PDF), or a set of photos. A PDF in the pick wins, then a document.
    final pdf = files.where((f) => f.extension?.toLowerCase() == 'pdf').firstOrNull;
    final doc = pdf == null ? files.where((f) => DocumentConverter.convertible(f.name)).firstOrNull : null;
    _picked = pdf ?? doc ?? files.first;
    _pickedCount = pdf != null || doc != null ? 1 : files.length;
    setState(() {
      _stage = _Stage.checking;
      _converting = doc == null ? null : DocumentConverter.kindOf(doc.name);
    });

    ImportCheck check;
    try {
      if (pdf != null) {
        check = await widget.capture.importPdf(pdf.path!, name: pdf.name);
      } else if (doc != null) {
        check = await widget.capture.importDocument(doc.path!, name: doc.name);
      } else {
        final images = files.where((f) => CaptureService.imageExtensions.contains(f.extension?.toLowerCase())).toList();
        check = await widget.capture.importImages(
          [for (final f in images) f.path!],
          name: images.length == 1 ? images.first.name : null,
        );
      }
    } catch (e) {
      debugPrint('S22 import: $e'); // a copy or read that failed: say it can't be opened, never sit on "Checking"
      check = const ImportCheck.refused(PdfProblem.damaged);
    }
    _finish(check);
  }

  Future<void> _submitPassword() async {
    final pw = _passwordController.text;
    if (pw.isEmpty || _picked?.path == null) return;
    setState(() => _stage = _Stage.checking);
    ImportCheck check;
    try {
      check = await widget.capture.importPdf(_picked!.path!, name: _picked!.name, password: pw);
    } catch (e) {
      debugPrint('S22 import: $e');
      check = const ImportCheck.refused(PdfProblem.damaged);
    }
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
    if (!mounted) {
      DocumentFiles.deleteQuietly(check.draft?.inboxDir); // closed while checking: the imported copy isn't wanted
      return;
    }
    if (check.draft != null) {
      widget.session.pendingCapture = check.draft;
      final target = widget.targetDocId;
      context.pushReplacement(target != null ? '/save?target=$target' : '/save');
      return;
    }
    setState(() {
      _problem = check.problem;
      _convertProblem = check.convertProblem;
      _converting = null;
      _stage = check.problem == PdfProblem.passwordProtected || check.problem == PdfProblem.wrongPassword
          ? _Stage.password
          : _Stage.refused;
    });
  }

  Future<void> _pasteDrive() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() => _driveError = 'Nothing to paste. Copy the Drive link first.');
      return;
    }
    _driveController.text = DriveLink.find(text)?.url ?? text;
    _driveController.selection = TextSelection.collapsed(offset: _driveController.text.length);
    _openDrive();
  }

  void _openDrive() {
    final text = _driveController.text.trim();
    if (text.isEmpty) {
      setState(() => _driveError = 'Paste a Google Drive link first.');
      return;
    }
    if (DriveLink.find(text) == null) {
      setState(() => _driveError = 'That isn’t a Google Drive link.');
      return;
    }
    setState(() => _driveError = null);
    context.pushReplacement(DriveImportScreen.location(text, target: widget.targetDocId));
  }

  void _toggleDrive() {
    setState(() => _driveOpen = !_driveOpen);
    if (_driveOpen) {
      // the field is the next thing to do: focus it (the scroll view keeps it and Import above the keyboard)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _driveFocus.requestFocus();
      });
    } else {
      _driveFocus.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    // a sheet from the bottom over the current screen, not a new screen (Mikky, 2026-12-01)
    return PlixSheetFrame(
      children: [
        if (_stage == _Stage.choose) _chooser(px) else _body(px),
      ],
    );
  }

  Widget _body(PlixThemeData px) {
    switch (_stage) {
      case _Stage.choose:
        return _chooser(px); // built by build() at the top of the screen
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
            ),
          ),
          primaryLabel: 'Open',
          onPrimary: _submitPassword,
          secondaryLabel: 'Close',
          onSecondary: () => context.pop(),
        );
      case _Stage.refused:
        final (art, text) = _convertProblem != null
            ? (
                's22-corrupt',
                _convertProblem == ConvertProblem.unavailable
                    ? 'On Android, import a PDF for now.'
                    : 'We couldn’t convert this file. Try saving it as a PDF.',
              )
            : switch (_problem) {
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

  /// Files, or a public Google Drive link. A lede, then two option cards in the quiet menu language (soft grey card,
  /// neutral icon tile, ink; no colour). Drive opens in place to its link field; Paste reads the clipboard on tap only.
  /// The × closes, so there's no Close button.
  Widget _chooser(PlixThemeData px) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return Padding(
      // the sheet frame already insets its content: no second inset, so title, cards and field share one edge (Mikky)
      padding: const EdgeInsets.fromLTRB(0, 0, 0, PlixSpace.s9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Bring your notes in', style: PlixType.headlineMedium.copyWith(color: px.ink)),
          ),
          const SizedBox(height: PlixSpace.s3),
          Text(
            widget.capture.converter.available
                ? 'Documents, slides and photos become pages you can read, mark up and keep.'
                : 'PDFs and photos become pages you can read, mark up and keep.',
            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
          ),
          const SizedBox(height: PlixSpace.s8),
          _ImportOption(
            icon: PlixIcons.fileImport,
            title: 'From your Files',
            caption: widget.capture.converter.available ? 'Documents, slides and photos on this phone' : 'PDFs and photos on this phone',
            trailing: Icon(PlixIcons.chev, size: PlixIcon.md, color: px.inkMuted),
            onTap: _pick,
          ),
          const SizedBox(height: PlixSpace.s5),
          _ImportOption(
            icon: PhosphorIconsRegular.googleDriveLogo,
            title: 'From Google Drive',
            caption: 'Paste a shared link',
            expanded: _driveOpen,
            trailing: AnimatedRotation(
              turns: _driveOpen ? 0.5 : 0,
              duration: reduce ? Duration.zero : motion.duration,
              curve: motion.curve,
              child: Icon(PhosphorIconsRegular.caretDown, size: PlixIcon.md, color: px.inkMuted),
            ),
            onTap: _toggleDrive,
            below: AnimatedSize(
              duration: motion.duration,
              curve: motion.curve,
              alignment: Alignment.topCenter,
              child: _driveOpen ? _driveForm(px) : const SizedBox(width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }

  /// The link field, one status line under it (helper, a found link, or what's wrong, always icon + words) and Import,
  /// which stays off until the field holds a Drive link.
  Widget _driveForm(PlixThemeData px) {
    final cs = Theme.of(context).colorScheme;
    final text = _driveController.text.trim();
    final link = text.isEmpty ? null : DriveLink.find(text);
    final (IconData icon, Color color, String words) = _driveError != null
        ? (PlixIcons.alert, cs.error, _driveError!)
        : link != null
            ? (
                PlixIcons.checkCircleFill,
                px.success,
                switch (link.kind) {
                  DriveLinkKind.folder => 'A Drive folder. You pick the files next.',
                  DriveLinkKind.file => 'A Drive file.',
                  _ => 'A Google file. It comes in as a PDF.',
                },
              )
            : text.isNotEmpty
                ? (PhosphorIconsRegular.info, px.inkMuted, 'Paste a drive.google.com or docs.google.com link.')
                : (PhosphorIconsRegular.info, px.inkMuted, 'Shared with ‘Anyone with the link’. Google Docs come in as PDFs.');
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s5, PlixSpace.s2, PlixSpace.s5, PlixSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _driveController,
            focusNode: _driveFocus,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.go,
            // keep the status line and Import above the keyboard too, not just the field
            scrollPadding: const EdgeInsets.only(bottom: PlixSpace.s14 + PlixC.buttonHeight),
            onSubmitted: (_) => _openDrive(),
            onChanged: (_) => setState(() => _driveError = null),
            style: PlixType.bodyLarge.copyWith(color: px.ink),
            decoration: InputDecoration(
              hintText: 'drive.google.com/…',
              prefixIcon: Icon(PhosphorIconsRegular.link, size: PlixIcon.md, color: px.inkMuted),
              suffixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(end: PlixSpace.s2),
                child: TextButton(
                  onPressed: _pasteDrive,
                  style: TextButton.styleFrom(foregroundColor: px.ink, minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
                  child: const Text('Paste'),
                ),
              ),
            ),
          ),
          const SizedBox(height: PlixSpace.s4),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: PlixSpace.s1),
                  child: Icon(icon, size: PlixIcon.sm, color: color),
                ),
                const SizedBox(width: PlixSpace.s3),
                Expanded(child: Text(words, style: PlixType.bodySmall.copyWith(color: _driveError != null ? cs.error : px.inkMuted))),
              ],
            ),
          ),
          const SizedBox(height: PlixSpace.s6),
          PlixQuietButton(dark: true, expand: true, label: 'Import', onTap: link != null ? _openDrive : null),
        ],
      ),
    );
  }

  Widget _checkingRow(PlixThemeData px) {
    final converting = _converting;
    if (converting != null) return _convertingBlock(px, converting);
    final f = _picked;
    final isPdf = f?.extension?.toLowerCase() == 'pdf';
    final name = isPdf || _pickedCount == 1 ? (f?.name ?? 'File') : '$_pickedCount photos';
    final mb = ((f?.size ?? 0) / (1024 * 1024)).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            label: '$name, checking',
            child: Row(
              children: [
                Icon(isPdf ? PhosphorIconsRegular.filePdf : PhosphorIconsRegular.image, size: PlixSpace.s9, color: px.ink),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
                      const SizedBox(height: PlixSpace.s1),
                      Text('$mb MB · Checking', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PlixSpace.s6),
          const LinearProgressIndicator(minHeight: 3),
          const SizedBox(height: PlixSpace.s5),
          Text('Then you pick where the pages go.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        ],
      ),
    );
  }

  /// A document becoming a PDF: the Plix logo fills while iOS draws it (no real progress to show, so it breathes).
  Widget _convertingBlock(PlixThemeData px, ConvertKind kind) {
    final name = _picked?.name ?? 'Your file';
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s7, PlixSpace.insetScreen, PlixSpace.s9),
      child: Semantics(
        liveRegion: true,
        label: '$name, ${kind.progressLabel}',
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DownloadLogo(progress: 0),
              const SizedBox(height: PlixSpace.s6),
              Text(name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
              const SizedBox(height: PlixSpace.s2),
              Text(kind.progressLabel, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              const SizedBox(height: PlixSpace.s5),
              Text('It becomes a PDF. Then you pick where the pages go.', textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One way in: a soft grey card (the quiet menu language, 2026-12-01) with a neutral icon tile, a title and a one-line
/// caption. [below] is shown inside the card under the row (Drive's link field). A 48 dp+ row, a neutral press wash.
class _ImportOption extends StatelessWidget {
  const _ImportOption({required this.icon, required this.title, required this.caption, required this.trailing, required this.onTap, this.expanded, this.below});

  final IconData icon;
  final String title;
  final String caption;
  final Widget trailing;
  final VoidCallback onTap;

  /// Non-null for an option that opens in place.
  final bool? expanded;
  final Widget? below;

  static const double _tile = 40; // the Scan / Import menu tile (library_menu.dart)

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final radius = BorderRadius.circular(PlixRadius.control);
    return Material(
      // white cards on the sheet's grey (the sheet is surface-container-low, so a same-colour card disappeared)
      color: Theme.of(context).brightness == Brightness.dark ? px.surfaceContainer : px.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: '$title, $caption',
            excludeSemantics: true,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget + PlixSpace.s6),
                child: Padding(
                  padding: const EdgeInsets.all(PlixSpace.s5),
                  child: Row(
                    children: [
                      Container(
                        width: _tile,
                        height: _tile,
                        decoration: BoxDecoration(color: px.ink.withValues(alpha: PlixOpacity.hover), borderRadius: radius),
                        child: Icon(icon, size: PlixC.menuIconSize, color: px.ink),
                      ),
                      const SizedBox(width: PlixSpace.s5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: PlixType.titleMedium.copyWith(color: px.ink)),
                            const SizedBox(height: PlixSpace.s1),
                            Text(caption, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                          ],
                        ),
                      ),
                      const SizedBox(width: PlixSpace.s4),
                      trailing,
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (below != null) below!,
        ],
      ),
    );
  }
}
