import 'package:flutter/foundation.dart';

/// One paragraph of a pasted transcript: where it starts (null when the paste had no times), its words, or a chapter
/// heading.
@immutable
class TranscriptParagraph {
  const TranscriptParagraph({this.seconds, required this.text, this.heading = false});

  final int? seconds;
  final String text;

  /// A chapter title YouTube puts between cues ("Intro", "Chapter 2: Enzymes").
  final bool heading;

  @override
  bool operator ==(Object other) =>
      other is TranscriptParagraph && other.seconds == seconds && other.text == text && other.heading == heading;

  @override
  int get hashCode => Object.hash(seconds, text, heading);

  @override
  String toString() => 'TranscriptParagraph(${heading ? 'heading ' : ''}$seconds, "$text")';
}

@immutable
class ParsedTranscript {
  const ParsedTranscript({required this.paragraphs, required this.timed, required this.cues});

  final List<TranscriptParagraph> paragraphs;

  /// Whether timestamps were found (paragraphs carry [TranscriptParagraph.seconds]).
  final bool timed;

  /// How many timestamped lines were read (0 when untimed).
  final int cues;

  bool get isEmpty => paragraphs.every((p) => p.heading) || paragraphs.isEmpty;

  static const empty = ParsedTranscript(paragraphs: [], timed: false, cues: 0);
}

/// Reads a transcript the student copied from YouTube (••• → Show transcript, select all, copy). No AI: only the
/// student's pasted words, regrouped. Lenient about the shapes YouTube's copy comes in:
///
/// * alternating lines: `0:00` then `Welcome back`, `12:34` then the next line, `1:02:03` past the hour;
/// * one line each: `0:00 Welcome back` (also `[0:00]`, `(0:00)`, `0:00 - text`);
/// * the newer panel's spoken-length lines right after a time (`2 seconds`, `1 minute, 5 seconds`), which are dropped;
/// * chapter headers: a short line with no end punctuation that sits between a cue's words and the next time
///   ("Intro", "Chapter 2: Enzymes"). It becomes a heading and starts a new paragraph.
///
/// Timed cues are grouped into paragraphs of about [groupSeconds] each, the first cue's time at the start. Untimed
/// text keeps its blank-line paragraphs (or, with no blank lines, groups of [untimedLines] lines).
ParsedTranscript parseTranscript(String raw, {int groupSeconds = 60, int untimedLines = 6}) {
  final lines = raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(' ', ' ')
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
      .toList();

  final timeCount = lines.where((l) => _timeOnly(l) != null || _timeLead(l) != null).length;
  if (timeCount == 0) return _untimed(lines, untimedLines);

  // ---- timed: read into cues and headings ----
  final cues = <_Cue>[];
  int? pendingTime; // a time line waiting for its words
  var lastWasTime = false;
  var cueCount = 0;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.isEmpty) continue;

    final only = _timeOnly(line);
    if (only != null) {
      pendingTime = only;
      lastWasTime = true;
      cueCount++;
      continue;
    }
    final lead = _timeLead(line);
    if (lead != null) {
      cues.add(_Cue(lead.$1, lead.$2));
      pendingTime = null;
      lastWasTime = false;
      cueCount++;
      continue;
    }
    if (lastWasTime && _spokenLength.hasMatch(line)) continue; // "2 seconds" right after "0:02"

    if (pendingTime != null) {
      cues.add(_Cue(pendingTime, line));
      pendingTime = null;
      lastWasTime = false;
      continue;
    }

    // words with no time of their own: a chapter header when the next line is a time, else more of the last cue
    final next = _nextNonEmpty(lines, i + 1);
    final beforeTime = next != null && (_timeOnly(next) != null || _timeLead(next) != null);
    if (beforeTime && _looksLikeHeading(line)) {
      cues.add(_Cue(null, line, heading: true));
    } else if (cues.isNotEmpty && !cues.last.heading) {
      cues[cues.length - 1] = _Cue(cues.last.seconds, '${cues.last.text} $line');
    } else {
      cues.add(_Cue(cues.isEmpty ? 0 : null, line)); // words before the first time
    }
    lastWasTime = false;
  }

  // ---- group into ~[groupSeconds] paragraphs ----
  final out = <TranscriptParagraph>[];
  int? paraStart;
  final buf = StringBuffer();
  void flush() {
    final t = buf.toString().trim();
    if (t.isNotEmpty) out.add(TranscriptParagraph(seconds: paraStart, text: t));
    buf.clear();
    paraStart = null;
  }

  for (final c in cues) {
    if (c.heading) {
      flush();
      out.add(TranscriptParagraph(text: c.text, heading: true));
      continue;
    }
    final at = c.seconds;
    if (paraStart != null && at != null && at - paraStart! >= groupSeconds) flush();
    if (buf.isEmpty) paraStart = at ?? paraStart;
    if (buf.isNotEmpty) buf.write(' ');
    buf.write(c.text);
  }
  flush();

  return ParsedTranscript(paragraphs: out, timed: true, cues: cueCount);
}

class _Cue {
  const _Cue(this.seconds, this.text, {this.heading = false});
  final int? seconds;
  final String text;
  final bool heading;
}

final RegExp _time = RegExp(r'^[\[(]?(?:(\d{1,2}):)?(\d{1,2}):(\d{2})[\])]?$');
final RegExp _lead = RegExp(r'^[\[(]?((?:\d{1,2}:)?\d{1,2}:\d{2})[\])]?\s*[-–—:]?\s+(.+)$');

/// "2 seconds", "1 minute, 5 seconds", "1 hour, 2 minutes": YouTube's spoken length under each time.
final RegExp _spokenLength = RegExp(r'^(\d+ hours?,? ?)?(\d+ minutes?,? ?)?(\d+ seconds?)?$');

int? _timeOnly(String line) {
  final m = _time.firstMatch(line);
  if (m == null) return null;
  return _seconds(m.group(1), m.group(2)!, m.group(3)!);
}

(int, String)? _timeLead(String line) {
  final m = _lead.firstMatch(line);
  if (m == null) return null;
  final t = _timeOnly(m.group(1)!);
  if (t == null) return null;
  return (t, m.group(2)!.trim());
}

int? _seconds(String? h, String m, String s) {
  final sec = int.parse(s);
  final min = int.parse(m);
  if (sec > 59) return null;
  if (h != null && min > 59) return null;
  return (h == null ? 0 : int.parse(h) * 3600) + min * 60 + sec;
}

String? _nextNonEmpty(List<String> lines, int from) {
  for (var i = from; i < lines.length; i++) {
    if (lines[i].isNotEmpty) return lines[i];
  }
  return null;
}

bool _looksLikeHeading(String line) =>
    line.length <= 60 && !RegExp(r'[.,;!?…"”’)\]]$').hasMatch(line) && !_spokenLength.hasMatch(line);

ParsedTranscript _untimed(List<String> lines, int perParagraph) {
  final hasBlank = lines.any((l) => l.isEmpty);
  final out = <TranscriptParagraph>[];
  final buf = <String>[];
  void flush() {
    if (buf.isNotEmpty) out.add(TranscriptParagraph(text: buf.join(' ')));
    buf.clear();
  }

  for (final l in lines) {
    if (l.isEmpty) {
      flush();
      continue;
    }
    buf.add(l);
    if (!hasBlank && buf.length >= perParagraph) flush();
  }
  flush();
  return ParsedTranscript(paragraphs: out, timed: false, cues: 0);
}
