import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/video/youtube_link.dart';

void main() {
  const id = 'dQw4w9WgXcQ';

  group('YoutubeLink.parse accepts', () {
    final cases = <String, YoutubeLink>{
      'https://www.youtube.com/watch?v=$id': const YoutubeLink(id),
      'https://youtube.com/watch?v=$id&list=PL123&index=2': const YoutubeLink(id),
      'http://www.youtube.com/watch?feature=share&v=$id': const YoutubeLink(id),
      'https://m.youtube.com/watch?v=$id': const YoutubeLink(id),
      'https://music.youtube.com/watch?v=$id': const YoutubeLink(id),
      'youtube.com/watch?v=$id': const YoutubeLink(id),
      'www.youtube.com/watch?v=$id': const YoutubeLink(id),
      'https://youtu.be/$id': const YoutubeLink(id),
      'https://youtu.be/$id?si=AbCdEf123': const YoutubeLink(id),
      'youtu.be/$id': const YoutubeLink(id),
      'https://www.youtube.com/shorts/$id': const YoutubeLink(id),
      'https://youtube.com/shorts/$id?feature=share': const YoutubeLink(id),
      'https://www.youtube.com/embed/$id': const YoutubeLink(id),
      'https://www.youtube-nocookie.com/embed/$id': const YoutubeLink(id),
      'https://www.youtube.com/live/$id': const YoutubeLink(id),
      'HTTPS://WWW.YOUTUBE.COM/watch?v=$id': const YoutubeLink(id),
      '  https://youtu.be/$id  ': const YoutubeLink(id),
    };
    cases.forEach((input, expected) {
      test(input, () => expect(YoutubeLink.parse(input), expected));
    });
  });

  group('start time', () {
    final cases = <String, int>{
      'https://www.youtube.com/watch?v=$id&t=90': 90,
      'https://www.youtube.com/watch?v=$id&t=90s': 90,
      'https://www.youtube.com/watch?v=$id&t=1m30s': 90,
      'https://www.youtube.com/watch?v=$id&t=1h2m3s': 3723,
      'https://www.youtube.com/watch?v=$id&t=2m': 120,
      'https://youtu.be/$id?t=42': 42,
      'https://youtu.be/$id?si=x&t=42': 42,
      'https://m.youtube.com/watch?v=$id&start=15': 15,
      'https://www.youtube.com/watch?v=$id#t=75': 75,
      'https://www.youtube.com/shorts/$id?t=5': 5,
      'https://www.youtube.com/watch?v=$id&t=garbage': 0,
      'https://www.youtube.com/watch?v=$id&t=-5': 0,
    };
    cases.forEach((input, seconds) {
      test(input, () => expect(YoutubeLink.parse(input)?.start, seconds));
    });
  });

  group('YoutubeLink.parse rejects', () {
    for (final input in [
      '',
      'MTH 101',
      'calculus past questions',
      'https://vimeo.com/123456789',
      'https://example.com/watch?v=$id',
      'https://notyoutube.com/watch?v=$id',
      'https://youtube.com.evil.example/watch?v=$id',
      'https://www.youtube.com/',
      'https://www.youtube.com/@somechannel',
      'https://www.youtube.com/playlist?list=PL123',
      'https://www.youtube.com/results?search_query=calculus',
      'https://www.youtube.com/watch?v=short',
      'https://www.youtube.com/watch?v=${id}x',
      'https://youtu.be/',
      'https://youtu.be/$id/extra',
      'ftp://youtu.be/$id',
      'javascript:alert(1)',
      'https://youtu.be/$id and more words',
    ]) {
      test(input.isEmpty ? '(empty)' : input, () => expect(YoutubeLink.parse(input), isNull));
    }
  });

  group('YoutubeLink.find', () {
    test('finds a link inside shared text', () {
      expect(YoutubeLink.find('Watch this before the test: https://youtu.be/$id?t=30.'), const YoutubeLink(id, start: 30));
    });
    test('finds a link in brackets', () {
      expect(YoutubeLink.find('(https://www.youtube.com/watch?v=$id)'), const YoutubeLink(id));
    });
    test('null without a YouTube link', () {
      expect(YoutubeLink.find('see https://example.com and MTH 101'), isNull);
    });
  });

  test('watchUrl is canonical and keeps the start time', () {
    expect(const YoutubeLink(id).watchUrl, 'https://www.youtube.com/watch?v=$id');
    expect(const YoutubeLink(id, start: 90).watchUrl, 'https://www.youtube.com/watch?v=$id&t=90s');
  });
}
