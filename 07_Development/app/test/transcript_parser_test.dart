import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/transcript_parser.dart';

String fixture(String name) => File('test/fixtures/transcripts/$name').readAsStringSync();

TranscriptParagraph p(int? s, String text) => TranscriptParagraph(seconds: s, text: text);
TranscriptParagraph h(String text) => TranscriptParagraph(text: text, heading: true);

void main() {
  test('alternating time and text lines group into ~1 minute paragraphs, time at the start', () {
    final t = parseTranscript(fixture('alternating.txt'));
    expect(t.timed, isTrue);
    expect(t.cues, 8);
    expect(t.paragraphs, [
      p(0,
          "welcome back everyone today we're looking at enzymes and how they lower activation energy first a quick recap of last week the lock and key model says the substrate fits the active site but induced fit is closer to what really happens"),
      p(65, 'the enzyme changes shape as the substrate binds let\'s look at an example with hexokinase'),
      p(132, "that's it for this part"),
    ]);
  });

  test('"0:00 text" lines, chapter headers and past-the-hour times', () {
    final t = parseTranscript(fixture('one_line_chapters.txt'));
    expect(t.cues, 7);
    expect(t.paragraphs, [
      h('Intro'),
      p(0, 'Welcome back. Today: enzymes. How they lower activation energy.'),
      h('Chapter 1: Models'),
      p(31, 'The lock and key model says the substrate fits the active site. But induced fit is closer to what really happens. The enzyme changes shape as the substrate binds.'),
      h('Worked example'),
      p(3723, "Hexokinase, step by step. That's it."),
    ]);
  });

  test('drops the spoken length under each time; CRLF line ends', () {
    final t = parseTranscript(fixture('spoken_lengths.txt'));
    expect(t.paragraphs, [p(0, 'Hello and welcome to the lecture'), p(70, 'Part two starts here')]);
  });

  test('no timestamps: keeps the blank-line paragraphs', () {
    final t = parseTranscript(fixture('untimed.txt'));
    expect(t.timed, isFalse);
    expect(t.cues, 0);
    expect(t.paragraphs, [
      p(null, "Welcome back everyone. Today we're looking at enzymes."),
      p(null, 'The lock and key model says the substrate fits the active site.'),
      p(null, 'Induced fit is closer to what really happens.'),
    ]);
  });

  test('no timestamps and no blank lines: groups of 6 lines', () {
    final t = parseTranscript([for (var i = 1; i <= 8; i++) 'line $i'].join('\n'));
    expect(t.paragraphs.map((x) => x.text), ['line 1 line 2 line 3 line 4 line 5 line 6', 'line 7 line 8']);
  });

  test('bracketed and dashed times, a wrapped line joins its cue', () {
    final t = parseTranscript('[0:05] First point\n(0:20) - Second point,\nwhich goes on.\n12:34 Later');
    expect(t.paragraphs, [p(5, 'First point Second point, which goes on.'), p(754, 'Later')]);
  });

  test('a time with no words after it is skipped; words before the first time start at 0:00', () {
    final t = parseTranscript('Some opening words.\n0:10\n0:12\nhello');
    expect(t.paragraphs, [p(0, 'Some opening words. hello')]);
  });

  test('impossible times are text, not times', () {
    final t = parseTranscript('0:75 is not a time\n0:10\nreal');
    expect(t.paragraphs.first.text, contains('0:75'));
  });

  test('empty and whitespace-only input', () {
    expect(parseTranscript('').isEmpty, isTrue);
    expect(parseTranscript(' \n\n  ').isEmpty, isTrue);
  });

  test('a custom group length', () {
    final t = parseTranscript('0:00\na\n0:20\nb\n0:40\nc', groupSeconds: 30);
    expect(t.paragraphs, [p(0, 'a b'), p(40, 'c')]);
  });
}
