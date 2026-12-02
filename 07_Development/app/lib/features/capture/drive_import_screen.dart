import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/capture_service.dart';
import '../../core/services/document_converter.dart';
import '../../core/services/document_files.dart';
import '../../core/services/drive_import.dart';
import '../../core/services/drive_link.dart';
import '../../core/services/local_notify.dart';
import '../../core/services/pdf_engine.dart';
import '../../core/services/resource_file_type.dart';
import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/download_logo.dart';
import '../../ui/plix_state.dart';
import '../explore/widgets/card_page_thumb.dart' show CourseCover;
import 'widgets/capture_state_view.dart';

/// "From Google Drive" (Mikky, 2026-12-01): a public Drive link pasted into Explore search, S22 or the copied-link
/// card lands here.
///
/// * A file: the Plix logo fills as it downloads, then the same check as S22 and the S21 save sheet. Google Docs,
///   Slides and Sheets come down as PDFs. On the iPhone, Word, PowerPoint, Excel, Keynote, Pages, Numbers and text
///   files are converted to a PDF on the phone ("Converting your slides…"); Android refuses them politely.
/// * A folder: a checklist of what's in it (no sizes: Drive's public folder view doesn't show them), Select all, then
///   each picked file downloads in turn into one new document (PDFs appended, photos as pages), with a line per file
///   and a summary before S21. Subfolders open as their own list.
class DriveImportScreen extends StatefulWidget {
  const DriveImportScreen({
    super.key,
    required this.session,
    required this.url,
    this.targetDocId,
    this.nested = false,
    this.parentTitle,
    this.capture = const CaptureService(),
    this.drive,
  });

  final AppSession session;

  /// What was pasted; the first Drive link in it is used.
  final String url;
  final String? targetDocId;

  /// A subfolder opened from a folder list: back, not close.
  final bool nested;

  /// The folder a subfolder was opened from, for the header's "Google Drive › CSC 201".
  final String? parentTitle;
  final CaptureService capture;

  /// Tests pass a fake; otherwise one per screen, closed when it goes.
  final DriveImport? drive;

  static String location(String url, {String? target, bool nested = false, String? parent}) => Uri(
        path: R.driveImport,
        queryParameters: {'url': url, if (target != null) 'target': target, if (nested) 'sub': '1', if (nested && parent != null) 'in': parent},
      ).toString();

  static Widget fromState(AppSession session, GoRouterState state) {
    final q = state.uri.queryParameters;
    return DriveImportScreen(session: session, url: q['url'] ?? '', targetDocId: q['target'], nested: q['sub'] == '1', parentTitle: q['in']);
  }

  @override
  State<DriveImportScreen> createState() => _DriveImportScreenState();
}

enum _Stage { loading, folder, importing, assembling, summary, problem }

enum _FileState { waiting, downloading, done, skipped }

class _Line {
  _Line(this.entry);
  final DriveEntry entry;
  _FileState state = _FileState.waiting;
  String? reason;
}

class _DriveImportScreenState extends State<DriveImportScreen> {
  late final DriveImport _drive = widget.drive ?? DriveImport();
  DriveLink? _link;
  Directory? _work;

  _Stage _stage = _Stage.loading;
  String _loadingTitle = 'Opening the link';
  String? _name;

  /// "Converting your slides…" while a downloaded document becomes a PDF; null otherwise.
  String? _convertingLabel;
  int _received = 0;
  int? _total;
  DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  DriveFolder? _folder;
  final Set<String> _selected = {};
  List<_Line> _lines = const [];
  int _current = 0;
  DriveBatchResult? _result;
  bool _handedOff = false;

  /// The folder list has scrolled its header away: the name moves up into the bar, over a hairline.
  bool _scrolled = false;

  // the problem state
  String _problemArt = 's32-download-failed';
  String _problemTitle = '';
  String _problemText = '';
  bool _canRetry = false;
  bool _offerOpenInDrive = false;

  @override
  void initState() {
    super.initState();
    _link = DriveLink.find(widget.url);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _drive.close();
    final work = _work;
    if (work != null) DocumentFiles.deleteQuietly(work.path); // the S21 draft is a copy in plix_inbox/
    final draft = _result?.check.draft;
    if (draft != null && !_handedOff) widget.capture.discard(draft);
    super.dispose();
  }

  Future<Directory> _workDir() async {
    if (_work != null) return _work!;
    String tmp;
    try {
      tmp = (await getTemporaryDirectory()).path;
    } catch (_) {
      tmp = Directory.systemTemp.path; // no path_provider (tests)
    }
    return _work = Directory('$tmp/plix-drive/${DateTime.now().microsecondsSinceEpoch}');
  }

  Future<void> _start() async {
    final link = _link;
    if (link == null) {
      _showProblem(art: 's22-corrupt', title: 'That isn’t a Drive link', text: 'Paste a Google Drive or Google Docs link, like drive.google.com/file/d/…');
      return;
    }
    setState(() {
      _stage = _Stage.loading;
      _loadingTitle = link.isFolder ? 'Opening the folder' : 'Getting the file';
      _name = null;
      _received = 0;
      _total = null;
    });
    if (link.isFolder) {
      await _loadFolder(link);
    } else {
      await _downloadOne(link);
    }
  }

  void _onProgress(int received, int? total) {
    final now = DateTime.now();
    final done = total != null && received >= total;
    if (!done && now.difference(_lastTick) < const Duration(milliseconds: 80)) return;
    _lastTick = now;
    if (!mounted) return;
    setState(() {
      _received = received;
      _total = total;
    });
  }

  // ---- A single file ----

  Future<void> _downloadOne(DriveLink link) async {
    DriveDownload dl;
    try {
      dl = await _drive.download(link, into: await _workDir(), onProgress: _onProgress);
    } on DriveImportException catch (e) {
      // open?id= could be a folder: try the folder list before saying it isn't there.
      if (link.ambiguous && e.problem == DriveProblem.notFound) {
        await _loadFolder(DriveLink(link.id, DriveLinkKind.folder, resourceKey: link.resourceKey));
        return;
      }
      _driveProblem(e.problem, folder: false);
      return;
    }
    if (!mounted) return;
    setState(() {
      _name = dl.name;
      _loadingTitle = 'Checking';
    });

    switch (dl.type) {
      case DriveFileType.office:
        if (!widget.capture.converter.available) {
          _showProblem(
            art: 's22-corrupt',
            title: dl.name,
            text: 'On Android, import a PDF for now. Ask for a PDF, or a Google Docs link (those come in as PDFs).',
          );
          return;
        }
        break;
      case DriveFileType.other:
        _showProblem(
          art: 's22-corrupt',
          title: dl.name,
          text: dl.kind == ResourceFileKind.video
              ? 'That’s a video. Plix keeps notes and PDFs; share a YouTube link to watch it in Plix.'
              : 'That file isn’t a PDF or a photo, so Plix can’t make pages from it.',
        );
        return;
      case DriveFileType.pdf:
      case DriveFileType.image:
        break;
    }

    ImportCheck check;
    try {
      switch (dl.type) {
        case DriveFileType.office:
          setState(() => _convertingLabel = DocumentConverter.kindOf(dl.file.path).progressLabel);
          check = await widget.capture.importDocument(dl.file.path, name: dl.name);
        case DriveFileType.pdf:
          check = await widget.capture.importPdf(dl.file.path, name: dl.name);
        default:
          check = await widget.capture.importImages([dl.file.path], name: dl.name);
      }
    } catch (e) {
      debugPrint('Drive import check: $e');
      check = dl.type == DriveFileType.office ? const ImportCheck.notConverted(ConvertProblem.failed) : const ImportCheck.refused(PdfProblem.damaged);
    }
    if (mounted) setState(() => _convertingLabel = null);
    if (!mounted) {
      DocumentFiles.deleteQuietly(check.draft?.inboxDir);
      return;
    }
    final draft = check.draft;
    if (draft != null) {
      _handOff(check);
      return;
    }
    if (check.convertProblem != null) {
      _showProblem(art: 's22-corrupt', title: dl.name, text: 'We couldn’t convert this file. Try saving it as a PDF.');
      return;
    }
    _showProblem(
      art: check.problem == PdfProblem.tooLarge ? 's22-too-big' : (check.problem == PdfProblem.passwordProtected ? 's22-password' : 's22-corrupt'),
      title: dl.name,
      text: switch (check.problem) {
        PdfProblem.tooLarge => 'That file is over 50 MB. A document holds up to 50 MB.',
        PdfProblem.tooManyPages => 'This PDF has more than 300 pages. A document holds up to 300.',
        PdfProblem.passwordProtected || PdfProblem.wrongPassword =>
          'This PDF has a password. Save it to Files from Drive, then import it here and enter the password once.',
        _ => 'We can’t open that file. Try another.',
      },
    );
  }

  void _handOff(ImportCheck check) {
    _handedOff = true;
    widget.session.pendingCapture = check.draft;
    widget.session.pendingCaptureFromDrive = true;
    final target = widget.targetDocId;
    context.pushReplacement(target != null ? '${R.s21}?target=$target' : R.s21);
  }

  // ---- A folder ----

  Future<void> _loadFolder(DriveLink link) async {
    if (mounted) setState(() => _loadingTitle = 'Opening the folder');
    DriveFolder folder;
    try {
      folder = await _drive.listFolder(link);
    } on DriveImportException catch (e) {
      _driveProblem(e.problem, folder: true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _folder = folder;
      _selected
        ..clear()
        ..addAll([for (final e in folder.files) if (e.type.importable) e.id]);
      _stage = _Stage.folder;
    });
  }

  List<DriveEntry> get _importable => [for (final e in _folder?.files ?? const <DriveEntry>[]) if (e.type.importable) e];

  Future<void> _importSelected() async {
    final folder = _folder;
    if (folder == null || _selected.isEmpty) return;
    final picked = [for (final e in folder.files) if (_selected.contains(e.id)) e];
    // a folder can take a while: ask now (once) so the iPhone can say when it's done if the student leaves the app
    LocalNotify.ensurePermission();
    setState(() {
      _lines = [for (final e in picked) _Line(e)];
      _current = 0;
      _stage = _Stage.importing;
    });

    final work = await _workDir();
    final downloads = <DriveDownload>[];
    final failed = <(String, String)>[];
    var budget = DriveImport.defaultMaxBytes; // the whole folder import, not each file
    for (var i = 0; i < _lines.length; i++) {
      if (!mounted) return;
      final line = _lines[i];
      setState(() {
        _current = i;
        _name = line.entry.name;
        _received = 0;
        _total = null;
        line.state = _FileState.downloading;
      });
      if (budget <= 0) {
        setState(() {
          line.state = _FileState.skipped;
          line.reason = 'Over the 100 MB limit for one import';
        });
        failed.add((line.entry.name, line.reason!));
        continue;
      }
      try {
        final dl = await _drive.download(line.entry.link, into: work, nameHint: line.entry.name, maxBytes: budget, onProgress: _onProgress);
        budget -= dl.bytes;
        downloads.add(dl);
        if (!mounted) return;
        setState(() {
          if (dl.type.savable || (dl.type == DriveFileType.office && widget.capture.converter.available)) {
            line.state = _FileState.done; // a document is converted when the pages are put together
          } else {
            line.state = _FileState.skipped;
            line.reason = dl.type == DriveFileType.office ? DriveImport.officeRefusal : 'Not a PDF or a photo';
          }
        });
      } on DriveImportException catch (e) {
        if (e.problem == DriveProblem.cancelled || !mounted) return;
        if (e.problem == DriveProblem.offline) {
          _driveProblem(DriveProblem.offline, folder: true);
          return;
        }
        final reason = switch (e.problem) {
          DriveProblem.private => 'Not shared publicly',
          DriveProblem.notFound => 'Drive couldn’t find it',
          DriveProblem.tooBig => 'Over the 100 MB limit',
          DriveProblem.busy => 'Downloaded too often today; try later',
          _ => 'Drive didn’t send it',
        };
        setState(() {
          line.state = _FileState.skipped;
          line.reason = reason;
        });
        failed.add((line.entry.name, reason));
      }
    }
    if (!mounted) return;

    setState(() {
      _stage = _Stage.assembling;
      _received = 0;
      _total = null;
    });
    DriveBatchResult result;
    try {
      result = await DriveImport.assemble(downloads, capture: widget.capture, title: folder.title, work: work);
    } catch (e) {
      debugPrint('Drive folder assemble: $e');
      result = const DriveBatchResult(check: ImportCheck.refused(PdfProblem.damaged), skipped: [], used: 0);
    }
    if (!mounted) {
      DocumentFiles.deleteQuietly(result.check.draft?.inboxDir);
      return;
    }
    final ready = result.check.draft != null;
    final name = folder.title ?? 'Your Drive folder';
    LocalNotify.showIfBackground(
      ready ? 'Drive folder ready' : 'Drive folder didn’t come through',
      ready
          ? '$name: ${result.used} ${result.used == 1 ? 'file' : 'files'} ready to save in Plix.'
          : 'Open Plix to see what happened with $name.',
    );
    // The assembler reports what it left out; the download failures are already on their lines.
    setState(() {
      _result = DriveBatchResult(check: result.check, skipped: [...failed, ...result.skipped], used: result.used);
      _stage = _Stage.summary;
    });
  }

  // ---- Problems ----

  void _driveProblem(DriveProblem p, {required bool folder}) {
    if (p == DriveProblem.cancelled || !mounted) return;
    final thing = folder ? 'folder' : 'file';
    final (art, title, text) = switch (p) {
      DriveProblem.private => (
          'not-permission',
          'Not shared publicly',
          'This $thing isn’t shared publicly. Ask for an ‘Anyone with the link’ share.',
        ),
      DriveProblem.notFound => (
          's32-unavailable',
          'Drive can’t find it',
          'The $thing may have been deleted, or it isn’t shared with ‘Anyone with the link’. Check the link, or ask whoever sent it.',
        ),
      DriveProblem.tooBig => ('s22-too-big', 'That file is too big', 'It’s over 100 MB, more than Plix brings in from Drive.'),
      DriveProblem.offline => ('s30-offline', 'You’re offline', 'The connection dropped. Connect to the internet and try again.'),
      DriveProblem.busy => (
          's32-download-failed',
          'Drive is busy with this file',
          'Google Drive says too many people downloaded it recently. Try again later.',
        ),
      DriveProblem.unreadableFolder => (
          's32-download-failed',
          'Couldn’t read this folder',
          'Google Drive sent the folder, but Plix couldn’t read its list of files. Open it in Drive and share the files one by one.',
        ),
      _ => ('s32-download-failed', 'That didn’t come through', 'Google Drive didn’t send the $thing. Try again in a moment.'),
    };
    _showProblem(
      art: art,
      title: title,
      text: text,
      retry: p == DriveProblem.offline || p == DriveProblem.busy || p == DriveProblem.failed,
      openInDrive: p == DriveProblem.unreadableFolder,
    );
  }

  void _showProblem({required String art, required String title, required String text, bool retry = false, bool openInDrive = false}) {
    if (!mounted) return;
    setState(() {
      _problemArt = art;
      _problemTitle = title;
      _problemText = text;
      _canRetry = retry;
      _offerOpenInDrive = openInDrive;
      _stage = _Stage.problem;
    });
  }

  Future<void> _openInDrive() async {
    final link = _link;
    if (link == null) return;
    await launchUrl(Uri.parse(link.url), mode: LaunchMode.externalApplication);
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    // a folder carries its own header; its name joins the bar only once that header has scrolled away
    final inFolder = _stage == _Stage.folder && (_folder?.entries.isNotEmpty ?? false);
    final String? title = inFolder ? (_scrolled ? (_folder?.title ?? 'Shared folder') : null) : 'From Google Drive';
    return Scaffold(
      backgroundColor: px.background,
      appBar: AppBar(
        backgroundColor: px.background,
        toolbarHeight: PlixC.appBarHeight,
        titleSpacing: PlixC.appBarTitleGap,
        leading: IconButton(
          icon: Icon(widget.nested ? PlixIcons.back : PhosphorIconsRegular.x, color: px.ink),
          tooltip: widget.nested ? 'Back' : 'Close',
          onPressed: () => context.pop(),
        ),
        title: title == null ? null : Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.headlineSmall.copyWith(color: px.ink)),
        shape: Border(bottom: BorderSide(color: inFolder && _scrolled ? px.line : px.background)),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: motion.duration,
          switchInCurve: motion.curve,
          child: KeyedSubtree(key: ValueKey(_stage), child: _body(px)),
        ),
      ),
    );
  }

  Widget _body(PlixThemeData px) => switch (_stage) {
        _Stage.loading => _centered(_progressBlock(px,
            title: _name ?? _loadingTitle, caption: _convertingLabel ?? _sizeCaption(checking: _loadingTitle == 'Checking'), unknown: _convertingLabel != null)),
        _Stage.folder => _folderList(px),
        _Stage.importing => _importing(px),
        _Stage.assembling => _centered(_progressBlock(px, title: 'Putting the pages together', caption: '${_lines.where((l) => l.state == _FileState.done).length} files', unknown: true)),
        _Stage.summary => _summary(px),
        _Stage.problem => _centered(CaptureStateView(
            art: _problemArt,
            title: _problemTitle,
            text: _problemText,
            primaryLabel: _canRetry ? 'Try again' : (_offerOpenInDrive ? 'Open in Drive' : 'Close'),
            primaryIcon: _canRetry ? PlixIcons.refresh : null,
            onPrimary: _canRetry ? _start : (_offerOpenInDrive ? _openInDrive : () => context.pop()),
            secondaryLabel: _canRetry || _offerOpenInDrive ? 'Close' : null,
            onSecondary: () => context.pop(),
          )),
      };

  Widget _centered(Widget child) => Center(child: SingleChildScrollView(child: child));

  String _sizeCaption({bool checking = false}) {
    if (checking) return 'Checking';
    String mb(int b) => (b / (1024 * 1024)).toStringAsFixed(1);
    final t = _total;
    if (t != null && t > 0) return '${mb(_received)} of ${mb(t)} MB';
    if (_received > 0) return '${mb(_received)} MB';
    return 'Connecting to Google Drive';
  }

  double get _fraction {
    final t = _total;
    if (t == null || t <= 0) return 0;
    return (_received / t).clamp(0.0, 1.0);
  }

  Widget _progressBlock(PlixThemeData px, {required String title, required String caption, bool unknown = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s7),
      child: Semantics(
        liveRegion: true,
        label: '$title, $caption',
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DownloadLogo(progress: unknown ? 0 : _fraction),
              const SizedBox(height: PlixSpace.s6),
              Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleMedium.copyWith(color: px.ink)),
              const SizedBox(height: PlixSpace.s1),
              Text(caption, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              const SizedBox(height: PlixSpace.s5),
              Text('Then you pick where the pages go.', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Folder checklist ----
  // Redesigned 2026-12-01 (Mikky: "make it neater and add the right icons", then "add OUR icons"): the × alone on the
  // bar; a header (Google Drive / parent, the folder's name, a quiet count); Folders and Files sections; Plix document
  // tiles (the course tint and code like Explore's cards, else the file type, the Plix symbol in the corner); one-line
  // names; checkboxes on the right; the Import button only once something is picked.

  /// A course code in a name: "1-BCH 303 cellular organisation.pdf" → "BCH 303".
  static final RegExp _codeIn = RegExp(r'(?<![A-Za-z])([A-Za-z]{3})[\s_-]?(\d{3})(?!\d)');

  static String? _courseCode(String? name) {
    final m = name == null ? null : _codeIn.firstMatch(name);
    return m == null ? null : '${m.group(1)!.toUpperCase()} ${m.group(2)}';
  }

  /// The folder's course: in its name, else the first file that names one. Files without a code of their own wear it.
  String? get _folderCode {
    final folder = _folder;
    if (folder == null) return null;
    return _courseCode(folder.title) ?? folder.files.map((e) => _courseCode(e.name)).whereType<String>().firstOrNull;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    final scrolled = n.metrics.pixels > PlixSpace.s14; // the folder's name has gone under the bar
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  Widget _folderList(PlixThemeData px) {
    final folder = _folder!;
    final importable = _importable;
    final allOn = importable.isNotEmpty && importable.every((e) => _selected.contains(e.id));
    if (folder.entries.isEmpty) {
      return _centered(CaptureStateView(
        art: 's11-empty-folder',
        title: 'This folder is empty',
        text: 'Nothing in it is shared yet. Ask whoever sent the link to check it.',
        primaryLabel: 'Close',
        onPrimary: () => context.pop(),
      ));
    }
    final n = _selected.length;
    final motion = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    final code = _folderCode;
    final counts = [
      if (folder.folders.isNotEmpty) PlixFormat.countNoun(folder.folders.length, 'folder', 'folders'),
      if (folder.files.isNotEmpty) PlixFormat.countNoun(folder.files.length, 'file', 'files'),
    ].join(' · ');
    return Column(
      children: [
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ListView(
              padding: const EdgeInsets.only(bottom: PlixSpace.s8),
              children: [
                _folderHeader(px, folder.title ?? 'Shared folder', counts),
                if (folder.folders.isNotEmpty) ...[
                  _sectionHeader(px, 'Folders'),
                  for (final e in folder.folders) _folderRow(px, e, parent: folder.title),
                ],
                if (folder.files.isNotEmpty) ...[
                  _sectionHeader(
                    px,
                    'Files',
                    action: importable.length > 1 ? (allOn ? 'Clear' : 'Select all') : null,
                    onAction: () => setState(() {
                      if (allOn) {
                        _selected.clear();
                      } else {
                        _selected.addAll(importable.map((e) => e.id));
                      }
                    }),
                  ),
                  for (final e in folder.files) _fileRow(px, e, fallbackCode: code),
                ],
              ],
            ),
          ),
        ),
        // the main action appears only once something is picked
        AnimatedSize(
          duration: motion.duration,
          curve: motion.curve,
          alignment: Alignment.topCenter,
          child: n == 0
              ? const SizedBox(width: double.infinity)
              : _bottomBar(
                  px,
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        n == 1 ? 'It becomes one document.' : 'They become one document, in the folder’s order.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                      ),
                      const SizedBox(height: PlixSpace.s4),
                      PlixQuietButton(
                        dark: true,
                        expand: true,
                        icon: PlixIcons.fileImport,
                        label: 'Import ${PlixFormat.countNoun(n, 'file', 'files')}',
                        onTap: _importSelected,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  /// Where it's from (Google Drive, or the folder it was opened from), the name big, then the count.
  Widget _folderHeader(PlixThemeData px, String title, String counts) {
    final parent = widget.parentTitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, PlixSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsRegular.googleDriveLogo, size: PlixIcon.sm, color: px.inkMuted),
              const SizedBox(width: PlixSpace.s3),
              Flexible(
                child: Text(
                  widget.nested && parent != null ? 'Google Drive  ›  $parent' : 'Google Drive',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlixSpace.s3),
          Semantics(
            header: true,
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.headlineMedium.copyWith(color: px.ink)),
          ),
          if (counts.isNotEmpty) ...[
            const SizedBox(height: PlixSpace.s2),
            Text(counts, style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(PlixThemeData px, String label, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen - PlixSpace.s5, 0),
        child: SizedBox(
          height: PlixSpace.touchTarget,
          child: Row(
            children: [
              Expanded(
                child: Semantics(header: true, child: Text(label, style: PlixType.titleSmall.copyWith(color: px.inkMuted))),
              ),
              if (action != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: px.ink,
                    padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5),
                    minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                    textStyle: PlixType.labelLarge,
                  ),
                  child: Text(action),
                ),
            ],
          ),
        ),
      );

  Widget _bottomBar(PlixThemeData px, Widget child) => DecoratedBox(
        decoration: BoxDecoration(color: px.background, border: Border(top: BorderSide(color: px.line))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, PlixSpace.s4),
          child: child,
        ),
      );

  /// A compact picker row: tile, one-line name over a caption, and a right-hand slot the width of a checkbox (the
  /// checkbox, a chevron, or nothing), so every row's right edge lines up on the screen inset.
  Widget _pickerRow(PlixThemeData px, {required Widget tile, required String name, required String caption, required Widget trailing, VoidCallback? onTap, bool dim = false}) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixSpace.s12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s2),
          child: Row(
            children: [
              Opacity(opacity: dim ? PlixOpacity.disabledContent : 1, child: tile),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodyLarge.copyWith(color: dim ? px.inkMuted : px.ink)),
                    Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                  ],
                ),
              ),
              const SizedBox(width: PlixSpace.s5),
              SizedBox(width: PlixC.checkboxSize, height: PlixSpace.touchTarget, child: Center(child: trailing)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _folderRow(PlixThemeData px, DriveEntry e, {String? parent}) => Semantics(
        button: true,
        label: '${e.name}, folder',
        excludeSemantics: true,
        child: _pickerRow(
          px,
          tile: _DriveTile.folder(),
          name: e.name,
          caption: 'Folder',
          trailing: Icon(PlixIcons.chev, size: PlixIcon.sm, color: px.inkMuted),
          onTap: () => context.push(DriveImportScreen.location(e.link.url, target: widget.targetDocId, nested: true, parent: parent)),
        ),
      );

  Widget _fileRow(PlixThemeData px, DriveEntry e, {String? fallbackCode}) {
    final ok = e.type.importable;
    final on = _selected.contains(e.id);
    final caption = [
      e.type.label,
      if (!ok) e.type.needsConversion ? 'not on Android yet' : 'not a document',
      if (ok && e.modified != null) e.modified!,
    ].join(' · ');
    void toggle() {
      HapticFeedback.selectionClick();
      setState(() => on ? _selected.remove(e.id) : _selected.add(e.id));
    }

    return MergeSemantics(
      child: _pickerRow(
        px,
        tile: _DriveTile.file(e, code: ok ? (_courseCode(e.name) ?? fallbackCode) : null),
        name: e.name,
        caption: caption,
        dim: !ok,
        onTap: ok ? toggle : null,
        trailing: ok
            // the box on the inset line; its 48 dp target overflows the 20 dp slot
            ? OverflowBox(
                maxWidth: PlixSpace.touchTarget,
                maxHeight: PlixSpace.touchTarget,
                child: Checkbox(value: on, onChanged: (_) => toggle()),
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _nameAndCaption(PlixThemeData px, String name, String caption) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodyLarge.copyWith(color: px.ink)),
          Text(caption, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
        ],
      );

  // ---- Importing a folder ----

  Widget _importing(PlixThemeData px) {
    final total = _lines.length;
    return ListView(
      padding: const EdgeInsets.only(bottom: PlixSpace.s7),
      children: [
        _progressBlockCompact(px, title: 'File ${_current + 1} of $total', caption: '${_name ?? ''} · ${_sizeCaption()}'),
        for (final l in _lines) _lineRow(px, l),
      ],
    );
  }

  Widget _progressBlockCompact(PlixThemeData px, {required String title, required String caption}) => Semantics(
        liveRegion: true,
        label: '$title. $caption',
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, PlixSpace.s6),
            child: Column(
              children: [
                DownloadLogo(progress: _fraction, size: 72),
                const SizedBox(height: PlixSpace.s5),
                Text(title, style: PlixType.titleMedium.copyWith(color: px.ink)),
                const SizedBox(height: PlixSpace.s1),
                Text(caption, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              ],
            ),
          ),
        ),
      );

  Widget _lineRow(PlixThemeData px, _Line l) {
    final cs = Theme.of(context).colorScheme;
    final (icon, color, caption) = switch (l.state) {
      _FileState.waiting => (PhosphorIconsRegular.circle, px.inkMuted, 'Waiting'),
      _FileState.downloading => (PlixIcons.download, px.ink, _sizeCaption()),
      _FileState.done => (PlixIcons.checkCircleFill, px.success, 'Ready'),
      _FileState.skipped => (PlixIcons.alert, cs.error, l.reason ?? 'Left out'),
    };
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s2),
          child: Row(
            children: [
              Opacity(
                opacity: l.state == _FileState.skipped ? PlixOpacity.disabledContent : 1,
                child: _DriveTile.file(l.entry, code: _courseCode(l.entry.name) ?? _folderCode),
              ),
              const SizedBox(width: PlixSpace.s4),
              Expanded(child: _nameAndCaption(px, l.entry.name, caption)),
              const SizedBox(width: PlixSpace.s3),
              Icon(icon, size: PlixIcon.md, color: color),
            ],
          ),
        ),
      ),
    );
  }

  // ---- Summary ----

  Widget _summary(PlixThemeData px) {
    final r = _result!;
    final draft = r.check.draft;
    if (draft == null) {
      final text = switch (r.check.problem) {
        PdfProblem.tooLarge => 'Together they come to over 50 MB, more than one document holds. Pick fewer files.',
        PdfProblem.tooManyPages => 'Together they come to over 300 pages, more than one document holds. Pick fewer files.',
        _ => 'None of the files you picked could be made into pages.',
      };
      return ListView(
        children: [
          CaptureStateView(
            art: r.check.problem == PdfProblem.tooLarge ? 's22-too-big' : 's22-corrupt',
            title: 'Nothing to save',
            text: text,
            primaryLabel: 'Pick again',
            onPrimary: () => setState(() => _stage = _Stage.folder),
            secondaryLabel: 'Close',
            onSecondary: () => context.pop(),
          ),
          for (final (name, reason) in r.skipped) _skippedRow(px, name, reason),
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, PlixSpace.s5, 0, PlixSpace.s6),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                child: Semantics(
                  header: true,
                  child: Text(
                    '${PlixFormat.countNoun(draft.pageCount, 'page', 'pages')} from ${PlixFormat.countNoun(r.used, 'file', 'files')}',
                    style: PlixType.headlineSmall.copyWith(color: px.ink),
                  ),
                ),
              ),
              const SizedBox(height: PlixSpace.s2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                child: Text(
                  r.skipped.isEmpty
                      ? 'Everything you picked is in, in the folder’s order. Next, name it and pick where it goes.'
                      : '${PlixFormat.countNoun(r.skipped.length, 'file was', 'files were')} left out. The rest are in, in the folder’s order.',
                  style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                ),
              ),
              if (r.skipped.isNotEmpty) const SizedBox(height: PlixSpace.s4),
              for (final (name, reason) in r.skipped) _skippedRow(px, name, reason),
            ],
          ),
        ),
        _bottomBar(
          px,
          PlixQuietButton(dark: true, expand: true, label: 'Continue', onTap: () => _handOff(r.check)),
        ),
      ],
    );
  }

  Widget _skippedRow(PlixThemeData px, String name, String reason) => MergeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s2),
            child: Row(
              children: [
                Icon(PlixIcons.alert, size: PlixIcon.md, color: Theme.of(context).colorScheme.error),
                const SizedBox(width: PlixSpace.s4),
                Expanded(child: _nameAndCaption(px, name, reason)),
              ],
            ),
          ),
        ),
      );
}

/// The Plix tile for a Drive item (Mikky, 2026-12-01: "add OUR icons"), 40 dp like the Scan / Import menu tiles.
/// * Folder: the neutral tile with Phosphor folder-simple Fill in ink.
/// * File: a small Plix document, the way Explore's cards stand in for a page (CourseCover): the Plix symbol in the
///   corner, and the course's subject letters ("BCH") on its subject tint when the name or the folder names a course,
///   else the file type ("PDF", "JPG", "DOCX") on the neutral tile.
class _DriveTile extends StatelessWidget {
  const _DriveTile.folder()
      : entry = null,
        code = null;
  const _DriveTile.file(DriveEntry this.entry, {this.code});

  final DriveEntry? entry;
  final String? code;

  static const double size = 40;

  String _typeMark(DriveEntry e) {
    final dot = e.name.lastIndexOf('.');
    final ext = dot > 0 ? e.name.substring(dot + 1).toUpperCase() : '';
    if (ext.isNotEmpty && ext.length <= 4 && RegExp(r'^[A-Z0-9]+$').hasMatch(ext)) return ext;
    return switch (e.type) {
      DriveEntryType.pdf => 'PDF',
      DriveEntryType.image => 'IMG',
      DriveEntryType.googleDoc || DriveEntryType.word => 'DOC',
      DriveEntryType.googleSlides || DriveEntryType.slides => 'PPT',
      DriveEntryType.googleSheet || DriveEntryType.sheet => 'XLS',
      DriveEntryType.video => 'VID',
      _ => 'FILE',
    };
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final night = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(PlixRadius.control);
    final neutral = px.ink.withValues(alpha: PlixOpacity.hover);
    final e = entry;
    if (e == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: neutral, borderRadius: radius),
        child: Icon(PlixIcons.folderFill, size: PlixC.menuIconSize, color: px.ink),
      );
    }
    final c = code;
    final tint = c == null ? null : CourseCover.tintFor(c);
    // as CourseCover: day = the Tag colour with its own ink; night = the colour as a wash over a raised surface
    final Color ground = tint == null ? neutral : (night ? Color.alphaBlend(tint.bg.withValues(alpha: 0.24), px.surfaceContainerHigh) : tint.bg);
    final Color ink = tint == null || night ? px.ink : tint.on;
    final mark = c == null ? _typeMark(e) : c.split(' ').first;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(PlixSpace.s3),
        decoration: BoxDecoration(color: ground, borderRadius: radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(
              night ? 'assets/images/logo/symbol/plix-symbol-small-reversed.svg' : 'assets/images/logo/symbol/plix-symbol-small.svg',
              width: PlixSpace.s5,
              height: PlixSpace.s5,
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.bottomStart,
              child: Text(mark, maxLines: 1, style: PlixType.labelMedium.copyWith(color: ink, fontWeight: FontWeight.w800, height: 1.0)),
            ),
          ],
        ),
      ),
    );
  }
}
