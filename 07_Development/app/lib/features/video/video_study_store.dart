import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A thought pinned to a moment in a video.
class VideoNote {
  const VideoNote({required this.seconds, required this.text, required this.createdAt});

  /// Where in the video, in whole seconds.
  final int seconds;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {'t': seconds, 'text': text, 'at': createdAt.toIso8601String()};

  static VideoNote? fromJson(Object? json) {
    if (json is! Map) return null;
    final t = json['t'];
    final text = json['text'];
    if (t is! num || text is! String || text.trim().isEmpty) return null;
    return VideoNote(
      seconds: t < 0 ? 0 : t.floor(),
      text: text,
      createdAt: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is VideoNote && other.seconds == seconds && other.text == text && other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(seconds, text, createdAt);
}

/// A video kept in Library › Bookmarks › Videos.
class SavedVideo {
  const SavedVideo({required this.id, required this.title, this.author, required this.savedAt});

  final String id;
  final String title;
  final String? author;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, if (author != null) 'author': author, 'at': savedAt.toIso8601String()};

  static SavedVideo? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final title = json['title'];
    return SavedVideo(
      id: id,
      title: title is String && title.trim().isNotEmpty ? title : 'YouTube video',
      author: json['author'] as String?,
      savedAt: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// "3:42", "12:05", "1:02:03". Negative or fractional input is floored at 0.
String formatVideoTime(num seconds) {
  final s = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
}

/// Notes, course and bookmark for study videos. On this phone only (SharedPreferences, JSON).
class VideoStudyStore {
  VideoStudyStore._();

  static String notesKey(String videoId) => 'video_notes.$videoId';
  static String courseKey(String videoId) => 'video_course.$videoId';
  static String transcriptKey(String videoId) => 'video_transcript.$videoId';
  static const savedKey = 'saved_videos';

  // ---- Notes ----

  /// The video's notes, earliest moment first. Bad JSON reads as no notes.
  static Future<List<VideoNote>> notes(String videoId) async {
    final prefs = await SharedPreferences.getInstance();
    return decodeNotes(prefs.getString(notesKey(videoId)));
  }

  static Future<void> saveNotes(String videoId, List<VideoNote> notes) async {
    final prefs = await SharedPreferences.getInstance();
    if (notes.isEmpty) {
      await prefs.remove(notesKey(videoId));
    } else {
      await prefs.setString(notesKey(videoId), jsonEncode(sortNotes(notes).map((n) => n.toJson()).toList()));
    }
  }

  /// Adds [note] and returns the sorted list as saved.
  static Future<List<VideoNote>> addNote(String videoId, VideoNote note) async {
    final list = sortNotes([...await notes(videoId), note]);
    await saveNotes(videoId, list);
    return list;
  }

  static Future<List<VideoNote>> removeNote(String videoId, VideoNote note) async {
    final list = (await notes(videoId)).where((n) => n != note).toList();
    await saveNotes(videoId, list);
    return list;
  }

  static List<VideoNote> decodeNotes(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return sortNotes(list.map(VideoNote.fromJson).whereType<VideoNote>().toList());
    } catch (_) {
      return [];
    }
  }

  /// By moment, then by when written (two notes at 3:42 keep their order).
  static List<VideoNote> sortNotes(List<VideoNote> notes) => [...notes]
    ..sort((a, b) {
      final t = a.seconds.compareTo(b.seconds);
      return t != 0 ? t : a.createdAt.compareTo(b.createdAt);
    });

  // ---- Course ----

  static Future<String?> course(String videoId) async {
    final prefs = await SharedPreferences.getInstance();
    final c = prefs.getString(courseKey(videoId))?.trim();
    return c == null || c.isEmpty ? null : c;
  }

  /// Null or blank clears it.
  static Future<void> setCourse(String videoId, String? code) async {
    final prefs = await SharedPreferences.getInstance();
    final c = normaliseCourseCode(code ?? '');
    if (c.isEmpty) {
      await prefs.remove(courseKey(videoId));
    } else {
      await prefs.setString(courseKey(videoId), c);
    }
  }

  /// "bch301" → "BCH 301", " csc  201 " → "CSC 201". Anything else is trimmed and kept as typed.
  static String normaliseCourseCode(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    final m = RegExp(r'^([A-Za-z]{2,4})\s?(\d{3}[A-Za-z]?)$').firstMatch(s);
    return m == null ? s : '${m.group(1)!.toUpperCase()} ${m.group(2)!.toUpperCase()}';
  }

  // ---- Transcript ----

  /// The transcript the student pasted for "Export notes" (their own copy from YouTube), or null.
  static Future<String?> transcript(String videoId) async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString(transcriptKey(videoId));
    return t == null || t.trim().isEmpty ? null : t;
  }

  /// Blank clears it. Capped at [maxTranscriptChars] (about a 6-hour talk) so one paste can't bloat the store.
  static Future<void> setTranscript(String videoId, String? text) async {
    final prefs = await SharedPreferences.getInstance();
    final t = text?.trim() ?? '';
    if (t.isEmpty) {
      await prefs.remove(transcriptKey(videoId));
    } else {
      await prefs.setString(transcriptKey(videoId), t.length > maxTranscriptChars ? t.substring(0, maxTranscriptChars) : t);
    }
  }

  static const int maxTranscriptChars = 400000;

  // ---- Saved videos ----

  /// Newest first.
  static Future<List<SavedVideo>> saved() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(savedKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list.map(SavedVideo.fromJson).whereType<SavedVideo>().toList()..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    } catch (_) {
      return [];
    }
  }

  static Future<bool> isSaved(String videoId) async => (await saved()).any((v) => v.id == videoId);

  /// Saves or unsaves; returns whether it's saved now.
  static Future<bool> toggleSaved(SavedVideo video) async {
    final list = await saved();
    final had = list.any((v) => v.id == video.id);
    final next = had ? list.where((v) => v.id != video.id).toList() : [video, ...list];
    await _writeSaved(next);
    return !had;
  }

  static Future<void> removeSaved(String videoId) async => _writeSaved((await saved()).where((v) => v.id != videoId).toList());

  static Future<void> _writeSaved(List<SavedVideo> list) async {
    final prefs = await SharedPreferences.getInstance();
    if (list.isEmpty) {
      await prefs.remove(savedKey);
    } else {
      await prefs.setString(savedKey, jsonEncode(list.map((v) => v.toJson()).toList()));
    }
  }
}
