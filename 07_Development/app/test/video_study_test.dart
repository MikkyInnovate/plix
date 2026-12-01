import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/video/focus_player_screen.dart' show embedUrl, videoReferer;
import 'package:plix/features/video/video_nav.dart';
import 'package:plix/features/video/video_study_store.dart';
import 'package:plix/features/video/youtube_link.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  group('formatVideoTime', () {
    final cases = <num, String>{
      0: '0:00',
      5: '0:05',
      59: '0:59',
      60: '1:00',
      222: '3:42',
      222.9: '3:42',
      725: '12:05',
      3600: '1:00:00',
      3723: '1:02:03',
      -4: '0:00',
      double.nan: '0:00',
    };
    cases.forEach((s, want) => test('$s → $want', () => expect(formatVideoTime(s), want)));
  });

  group('notes persistence', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts empty', () async => expect(await VideoStudyStore.notes(id), isEmpty));

    test('adds, sorts by moment and survives a re-read', () async {
      final a = VideoNote(seconds: 222, text: 'Soft skill: listening', createdAt: DateTime(2026, 12, 1, 10));
      final b = VideoNote(seconds: 30, text: 'Intro', createdAt: DateTime(2026, 12, 1, 11));
      final c = VideoNote(seconds: 222, text: 'Second thought at the same moment', createdAt: DateTime(2026, 12, 1, 12));
      await VideoStudyStore.addNote(id, a);
      await VideoStudyStore.addNote(id, b);
      final after = await VideoStudyStore.addNote(id, c);
      expect(after, [b, a, c]);
      expect(await VideoStudyStore.notes(id), [b, a, c]);
      expect(await VideoStudyStore.notes('aaaaaaaaaaa'), isEmpty, reason: 'per video');
    });

    test('removes one, and the key goes when the last one does', () async {
      final a = VideoNote(seconds: 10, text: 'a', createdAt: DateTime(2026));
      final b = VideoNote(seconds: 20, text: 'b', createdAt: DateTime(2026));
      await VideoStudyStore.saveNotes(id, [b, a]);
      expect(await VideoStudyStore.removeNote(id, a), [b]);
      await VideoStudyStore.removeNote(id, b);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(VideoStudyStore.notesKey(id)), isFalse);
    });

    test('bad JSON reads as no notes; bad entries are skipped', () async {
      expect(VideoStudyStore.decodeNotes('not json'), isEmpty);
      expect(VideoStudyStore.decodeNotes('{"t":1}'), isEmpty);
      final notes = VideoStudyStore.decodeNotes('[{"t":5.7,"text":"ok","at":"2026-12-01T00:00:00.000"},{"t":"x","text":"no"},{"t":3,"text":"  "}]');
      expect(notes.single.seconds, 5);
      expect(notes.single.text, 'ok');
    });
  });

  group('course and saved videos', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('course codes are tidied, and blank clears', () async {
      expect(VideoStudyStore.normaliseCourseCode('bch301'), 'BCH 301');
      expect(VideoStudyStore.normaliseCourseCode('  csc   201 '), 'CSC 201');
      expect(VideoStudyStore.normaliseCourseCode('GST 111'), 'GST 111');
      expect(VideoStudyStore.normaliseCourseCode('Soft skills'), 'Soft skills');
      await VideoStudyStore.setCourse(id, 'bch 301');
      expect(await VideoStudyStore.course(id), 'BCH 301');
      await VideoStudyStore.setCourse(id, '');
      expect(await VideoStudyStore.course(id), isNull);
    });

    test('bookmark toggles', () async {
      final v = SavedVideo(id: id, title: 'Talk', savedAt: DateTime(2026));
      expect(await VideoStudyStore.toggleSaved(v), isTrue);
      expect(await VideoStudyStore.isSaved(id), isTrue);
      expect((await VideoStudyStore.saved()).single.title, 'Talk');
      expect(await VideoStudyStore.toggleSaved(v), isFalse);
      expect(await VideoStudyStore.saved(), isEmpty);
    });
  });

  group('player navigation stays in Plix', () {
    VideoNav nav(String url, {bool main = true}) => videoNavDecision(url, isMainFrame: main, videoId: id, referer: videoReferer);

    test('sub-frames and our page load', () {
      expect(nav('https://www.youtube.com/watch?v=$id', main: false), VideoNav.allow);
      expect(nav('$videoReferer/'), VideoNav.allow);
      expect(nav('about:blank'), VideoNav.allow);
    });
    test('the embed page and the player hosts load', () {
      expect(nav('https://www.youtube-nocookie.com/embed/$id?playsinline=1'), VideoNav.allow);
      expect(nav('https://www.youtube.com/embed/$id'), VideoNav.allow);
      expect(nav('https://rr3---sn-abc.googlevideo.com/videoplayback?x=1'), VideoNav.allow);
      expect(nav('https://consent.youtube.com/m?continue=x'), VideoNav.allow);
      expect(nav('https://accounts.google.com/ServiceLogin'), VideoNav.allow);
    });
    test('this video stays; another opens in Plix', () {
      expect(nav('https://www.youtube.com/watch?v=$id&feature=emb_logo'), VideoNav.stay);
      expect(nav('https://youtu.be/$id'), VideoNav.stay);
      expect(nav('https://www.youtube.com/watch?v=aaaaaaaaaaa'), VideoNav.openInPlix);
    });
    test('only the rest goes out, and app schemes never do', () {
      expect(nav('https://www.youtube.com/'), VideoNav.external);
      expect(nav('https://www.youtube.com/@growthmindset'), VideoNav.external);
      expect(nav('https://example.com/x'), VideoNav.external);
      expect(nav('youtube://watch?v=$id'), VideoNav.stay);
      expect(nav('intent://watch#Intent;end'), VideoNav.stay);
    });
    test('log form is host + path (+ id)', () {
      expect(videoNavLogUrl('https://www.youtube.com/watch?v=$id&si=abc'), 'www.youtube.com/watch?v=$id');
    });
  });

  test('embed URL carries the documented parameters', () {
    final u = Uri.parse(embedUrl(const YoutubeLink(id, start: 42)));
    expect(u.host, 'www.youtube-nocookie.com');
    expect(u.path, '/embed/$id');
    expect(u.queryParameters, containsPair('playsinline', '1'));
    expect(u.queryParameters, containsPair('rel', '0'));
    expect(u.queryParameters, containsPair('enablejsapi', '1'));
    expect(u.queryParameters, containsPair('origin', videoReferer));
    expect(u.queryParameters, containsPair('start', '42'));
  });
}
