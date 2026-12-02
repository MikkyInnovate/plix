import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Review notes from the phone. Test builds only: `--dart-define=ANNOTATE=true`. Not part of Plix.
///
/// The pen freezes the screen; circle or tap what's wrong, type (or dictate) the note, Send. Each note is a PNG and a
/// JSON in Documents/annotations, which the Mac copies over the cable. Nothing goes over the network.
const bool annotateOn = bool.fromEnvironment('ANNOTATE');

/// A line for the Mac beside the notes (test builds only).
Future<void> annotateLog(String line) async {
  if (!annotateOn) return;
  try {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/annotations');
    await dir.create(recursive: true);
    await File('${dir.path}/log.txt').writeAsString('${DateTime.now().toIso8601String()} $line\n', mode: FileMode.append, flush: true);
  } catch (_) {}
}

/// Where the app is, for the note.
typedef WhereAmI = String Function();

class AnnotateLayer extends StatefulWidget {
  const AnnotateLayer({super.key, required this.child, required this.where, this.directory});

  final Widget child;
  final WhereAmI where;

  /// For tests.
  final Future<Directory> Function()? directory;

  @override
  State<AnnotateLayer> createState() => _AnnotateLayerState();
}

class _AnnotateLayerState extends State<AnnotateLayer> {
  final GlobalKey _shot = GlobalKey();
  ui.Image? _frozen;
  String _where = '';
  Offset? _pen; // the pen's centre, once dragged
  String? _toast;

  Future<void> _freeze() async {
    final boundary = _shot.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final image = await boundary.toImage(pixelRatio: math.min(View.of(context).devicePixelRatio, 2));
      if (!mounted) return image.dispose();
      setState(() {
        _where = widget.where();
        _frozen = image;
        _toast = null;
      });
    } catch (_) {
      _say('Couldn’t freeze the screen. Try again.');
    }
  }

  void _close() {
    setState(() {
      _frozen?.dispose();
      _frozen = null;
    });
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() => _toast = text);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _toast == text) setState(() => _toast = null);
    });
  }

  Future<bool> _send(List<List<Offset>> marks, String note) async {
    final image = _frozen!;
    final size = MediaQuery.sizeOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawImage(image, Offset.zero, Paint());
    final k = image.width / size.width;
    canvas.scale(k);
    paintMarks(canvas, marks);
    final pic = rec.endRecording();
    final out = await pic.toImage(image.width, image.height);
    try {
      final bytes = (await out.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final root = await (widget.directory ?? getApplicationDocumentsDirectory)();
      final dir = Directory('${root.path}/annotations');
      await dir.create(recursive: true);
      final id = DateTime.now().toUtc().millisecondsSinceEpoch.toString();
      await File('${dir.path}/$id.png').writeAsBytes(bytes, flush: true);
      // The JSON lands last and whole, so a copy never finds half a note.
      final tmp = File('${dir.path}/$id.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'id': id,
          'note': note,
          'where': _where,
          'dark': dark,
          'screen': [size.width, size.height],
          'marks': [
            for (final m in marks) [for (final p in m) [p.dx.round(), p.dy.round()]],
          ],
        }),
        flush: true,
      );
      await tmp.rename('${dir.path}/$id.json');
      return true;
    } catch (_) {
      return false;
    } finally {
      pic.dispose();
      out.dispose();
    }
  }

  @override
  void dispose() {
    _frozen?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.viewPaddingOf(context);
    const double d = PlixSpace.touchTarget;
    final pen = _pen ?? Offset(size.width - d / 2 - PlixSpace.s2, size.height * 0.42);
    final cs = Theme.of(context).colorScheme;
    return Stack(
      children: [
        RepaintBoundary(key: _shot, child: widget.child),
        if (_frozen == null)
          Positioned(
            left: pen.dx - d / 2,
            top: pen.dy - d / 2,
            child: Semantics(
              button: true,
              label: 'Mark something to fix',
              onTap: _freeze,
              child: GestureDetector(
                onTap: _freeze,
                onPanUpdate: (e) => setState(() {
                  final p = pen + e.delta;
                  _pen = Offset(p.dx.clamp(d / 2, size.width - d / 2), p.dy.clamp(pad.top + d / 2, size.height - pad.bottom - d / 2));
                }),
                child: Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(color: cs.inverseSurface.withValues(alpha: 0.8), shape: BoxShape.circle),
                  child: Icon(PhosphorIconsRegular.pencilSimple, size: PlixIcon.md, color: cs.onInverseSurface),
                ),
              ),
            ),
          ),
        if (_frozen case final image?)
          Positioned.fill(
            child: Overlay(
              key: ValueKey(image),
              initialEntries: [
                OverlayEntry(
                  builder: (_) => _Marker(
                    image: image,
                    where: _where,
                    onCancel: _close,
                    onSend: (marks, note) async {
                      final ok = await _send(marks, note);
                      if (!mounted) return;
                      if (ok) {
                        HapticFeedback.mediumImpact();
                        _close();
                      }
                      _say(ok ? 'Sent to Claude' : 'Couldn’t save that note. Try again.');
                    },
                  ),
                ),
              ],
            ),
          ),
        if (_toast case final text?)
          Positioned(
            left: 0,
            right: 0,
            top: pad.top + PlixSpace.s4,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s6, vertical: PlixSpace.s4),
                  decoration: ShapeDecoration(color: cs.inverseSurface, shape: const StadiumBorder()),
                  child: Text(text, style: PlixType.labelLarge.copyWith(color: cs.onInverseSurface, decoration: TextDecoration.none)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The marks, in screen points: a ring for a tap, a line for a drawing.
void paintMarks(Canvas canvas, List<List<Offset>> marks) {
  for (final m in marks) {
    if (m.isEmpty) continue;
    final dot = m.every((p) => (p - m.first).distance < 8);
    for (final (color, w) in const [(Color(0xFFFFFFFF), 7.0), (Color(0xFFE5154A), 4.0)]) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w;
      if (dot) {
        canvas.drawCircle(m.first, 22, paint);
      } else {
        canvas.drawPath(Path()..addPolygon(m, false), paint);
      }
    }
  }
}

class _Marker extends StatefulWidget {
  const _Marker({required this.image, required this.where, required this.onCancel, required this.onSend});

  final ui.Image image;
  final String where;
  final VoidCallback onCancel;
  final Future<void> Function(List<List<Offset>> marks, String note) onSend;

  @override
  State<_Marker> createState() => _MarkerState();
}

class _MarkerState extends State<_Marker> {
  final List<List<Offset>> _marks = [];
  final TextEditingController _note = TextEditingController();
  bool _sending = false;

  // Voice note: speech becomes text in the note, on the phone (Apple Speech), so the Mac reads it like a typed note.
  final SpeechToText _speech = SpeechToText();
  bool _listening = false;
  String _before = ''; // what was typed before the mic was pressed
  String? _micProblem;

  @override
  void dispose() {
    _speech.cancel();
    _note.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await _speech.initialize(
      onStatus: (status) {
        if (mounted && (status == SpeechToText.doneStatus || status == SpeechToText.notListeningStatus)) {
          setState(() => _listening = false);
        }
      },
      onError: (e) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!mounted) return;
    if (!ok) return setState(() => _micProblem = 'Allow the microphone and speech in Settings, then try again.');
    HapticFeedback.selectionClick();
    _before = _note.text.trim();
    setState(() {
      _listening = true;
      _micProblem = null;
    });
    await _speech.listen(
      onResult: _heard,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(minutes: 3),
        pauseFor: const Duration(seconds: 6),
      ),
    );
  }

  void _heard(SpeechRecognitionResult result) {
    if (!mounted) return;
    final words = result.recognizedWords.trim();
    final text = [if (_before.isNotEmpty) _before, if (words.isNotEmpty) words].join(' ');
    setState(() {
      _note.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    });
  }

  Future<void> _send() async {
    if (_sending) return;
    if (_listening) {
      await _speech.stop();
      _listening = false;
    }
    setState(() => _sending = true);
    await widget.onSend(_marks, _note.text.trim());
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final media = MediaQuery.of(context);
    final double bottom = math.max(media.viewInsets.bottom, media.viewPadding.bottom);
    return Material(
      color: px.background,
      child: Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                FocusScope.of(context).unfocus();
                setState(() => _marks.add([e.localPosition]));
              },
              onPointerMove: (e) => setState(() => _marks.last.add(e.localPosition)),
              child: CustomPaint(
                foregroundPainter: _MarksPainter(_marks),
                child: RawImage(image: widget.image, fit: BoxFit.fill),
              ),
            ),
          ),
          Positioned(
            left: PlixSpace.s4,
            right: PlixSpace.s4,
            bottom: bottom + PlixSpace.s3,
            child: Material(
              color: px.surface,
              elevation: 8,
              borderRadius: BorderRadius.circular(PlixRadius.card),
              child: Padding(
                padding: const EdgeInsets.all(PlixSpace.s4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _note,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: _listening ? 'Listening…' : 'Mark it, then say what to change',
                        suffixIcon: IconButton(
                          tooltip: _listening ? 'Stop the voice note' : 'Record a voice note',
                          onPressed: _toggleMic,
                          color: _listening ? px.primary : px.inkMuted,
                          icon: Icon(_listening ? PhosphorIconsFill.stop : PhosphorIconsRegular.microphone),
                        ),
                      ),
                    ),
                    if (_micProblem != null)
                      Padding(
                        padding: const EdgeInsets.only(top: PlixSpace.s2),
                        child: Text(_micProblem!, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                      ),
                    const SizedBox(height: PlixSpace.s3),
                    Row(
                      children: [
                        TextButton(onPressed: widget.onCancel, child: const Text('Cancel')),
                        TextButton(
                          onPressed: _marks.isEmpty ? null : () => setState(_marks.removeLast),
                          child: const Text('Undo'),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: _sending || (_marks.isEmpty && _note.text.trim().isEmpty) ? null : _send,
                          child: Text(_sending ? 'Sending' : 'Send'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarksPainter extends CustomPainter {
  _MarksPainter(this.marks) : _n = marks.fold(0, (a, m) => a + m.length + 1);
  final List<List<Offset>> marks;
  final int _n;

  @override
  void paint(Canvas canvas, Size size) => paintMarks(canvas, marks);

  @override
  bool shouldRepaint(_MarksPainter old) => old._n != _n;
}
