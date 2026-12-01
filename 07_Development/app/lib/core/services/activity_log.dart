import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the student did (or what happened to their work). Each kind says which Activity filter it sits under.
enum ActivityKind {
  scanned(ActivityScope.mine),
  imported(ActivityScope.mine),
  addedPages(ActivityScope.mine),
  editedPage(ActivityScope.mine),
  deletedPage(ActivityScope.mine),
  movedPages(ActivityScope.mine),
  deletedDoc(ActivityScope.mine),
  erasedDoc(ActivityScope.mine),
  restored(ActivityScope.mine),
  renamed(ActivityScope.mine),
  published(ActivityScope.mine),
  updatedPublished(ActivityScope.mine),
  sent(ActivityScope.mine),
  received(ActivityScope.mine),
  exportedNotes(ActivityScope.mine),
  slidesPdf(ActivityScope.mine),
  driveImport(ActivityScope.mine),
  helped(ActivityScope.mine),
  points(ActivityScope.mine),
  downloaded(ActivityScope.explore),
  bookmarked(ActivityScope.explore),
  unbookmarked(ActivityScope.explore),
  opened(ActivityScope.explore),
  signedIn(ActivityScope.account);

  const ActivityKind(this.scope);
  final ActivityScope scope;
}

/// The Activity screen's filter: All · My documents · Explore. Account rows only show under All.
enum ActivityScope { mine, explore, account }

/// How an entry can be reversed while that's still possible.
/// * `trash`: the document sits in Recently deleted ([docId]).
/// * `history`: a saved version of [docId] ([entryId]), the state just before the action.
/// * `bookmark`: put back (or take off again) the bookmark on [resourceId]; only while the app holds the resource.
@immutable
class ActivityUndo {
  const ActivityUndo.trash(String this.docId)
      : kind = 'trash',
        entryId = null,
        resourceId = null;
  const ActivityUndo.history(String this.docId, String this.entryId)
      : kind = 'history',
        resourceId = null;
  const ActivityUndo.bookmark(String this.resourceId)
      : kind = 'bookmark',
        docId = null,
        entryId = null;
  const ActivityUndo._(this.kind, this.docId, this.entryId, this.resourceId);

  final String kind;
  final String? docId;
  final String? entryId;
  final String? resourceId;

  Map<String, dynamic> toJson() => {'k': kind, if (docId != null) 'd': docId, if (entryId != null) 'e': entryId, if (resourceId != null) 'r': resourceId};

  static ActivityUndo? fromJson(Object? j) {
    if (j is! Map) return null;
    final k = j['k'];
    if (k is! String) return null;
    return ActivityUndo._(k, j['d'] as String?, j['e'] as String?, j['r'] as String?);
  }
}

@immutable
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.at,
    this.target,
    this.route,
    this.undo,
    this.undone = false,
  });

  final String id;
  final ActivityKind kind;

  /// The short sentence shown, e.g. "Deleted page 4 of MTH 101 notes".
  final String title;
  final DateTime at;

  /// The document or resource it's about (a docId or resourceId).
  final String? target;

  /// Where tapping the row goes (a go_router location), when there's somewhere to go.
  final String? route;
  final ActivityUndo? undo;

  /// Reversed from Activity or the snackbar; the row stops offering Undo.
  final bool undone;

  ActivityEntry copyWith({bool? undone}) =>
      ActivityEntry(id: id, kind: kind, title: title, at: at, target: target, route: route, undo: undo, undone: undone ?? this.undone);

  Map<String, dynamic> toJson() => {
        'id': id,
        'k': kind.name,
        't': title,
        'at': at.millisecondsSinceEpoch,
        if (target != null) 'tg': target,
        if (route != null) 'r': route,
        if (undo != null) 'u': undo!.toJson(),
        if (undone) 'x': true,
      };

  static ActivityEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = ActivityKind.values.asNameMap()[j['k']];
    final at = j['at'];
    if (kind == null || at is! int || j['id'] is! String || j['t'] is! String) return null;
    return ActivityEntry(
      id: j['id'] as String,
      kind: kind,
      title: j['t'] as String,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      target: j['tg'] as String?,
      route: j['r'] as String?,
      undo: ActivityUndo.fromJson(j['u']),
      undone: j['x'] == true,
    );
  }
}

/// The student's own activity, kept on this phone only (SharedPreferences; it never leaves the phone): an append-only
/// list, newest first, capped at [cap] entries. Every call site is one line (`ActivityLog.add(...)`) where the action
/// has succeeded; nothing here throws.
abstract final class ActivityLog {
  static const cap = 500;
  static const prefsKey = 'activity_log_v1';

  /// Newest first.
  static final ValueNotifier<List<ActivityEntry>> entries = ValueNotifier(const []);

  static Future<void>? _loading;
  static bool _loaded = false;
  static int _seq = 0;

  /// Reads the saved log once. Entries added before it finishes are kept on top.
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      final saved = <ActivityEntry>[];
      if (raw != null) {
        for (final j in (jsonDecode(raw) as List<dynamic>)) {
          final e = ActivityEntry.fromJson(j);
          if (e != null) saved.add(e);
        }
      }
      final early = entries.value;
      final ids = {for (final e in early) e.id};
      entries.value = _capped([...early, ...saved.where((e) => !ids.contains(e.id))]);
    } catch (e) {
      debugPrint('ActivityLog.load: $e');
    }
    _loaded = true;
    if (_dirty) _save();
  }

  static List<ActivityEntry> _capped(List<ActivityEntry> list) => list.length > cap ? list.sublist(0, cap) : list;

  /// Adds one entry and returns it. [dedupeWithin]: the same kind on the same target that recently is only moved up
  /// (opening one resource five times is one row).
  static ActivityEntry add(
    ActivityKind kind,
    String title, {
    String? target,
    String? route,
    ActivityUndo? undo,
    DateTime? at,
    Duration? dedupeWithin,
  }) {
    final now = at ?? DateTime.now();
    var list = entries.value;
    if (dedupeWithin != null && target != null) {
      list = [
        for (final e in list)
          if (!(e.kind == kind && e.target == target && now.difference(e.at) < dedupeWithin)) e,
      ];
    }
    final entry = ActivityEntry(
      id: '${now.microsecondsSinceEpoch}_${_seq++}',
      kind: kind,
      title: title,
      at: now,
      target: target,
      route: route,
      undo: undo,
    );
    entries.value = _capped([entry, ...list]);
    _save();
    return entry;
  }

  /// The row was reversed; it keeps its place and stops offering Undo.
  static void markUndone(String id) {
    _mark((e) => e.id == id);
  }

  /// Marks every entry whose undo points at [undo]'s target as reversed (a restore from Recently deleted or History
  /// done elsewhere than the row itself).
  static void markUndoneWhere(bool Function(ActivityUndo u) test) {
    _mark((e) => e.undo != null && test(e.undo!));
  }

  static void _mark(bool Function(ActivityEntry e) test) {
    final hits = entries.value.where((e) => !e.undone && test(e)).toSet();
    if (hits.isEmpty) return;
    entries.value = [for (final e in entries.value) hits.contains(e) ? e.copyWith(undone: true) : e];
    _save();
  }

  static bool has(ActivityKind kind, String target) => entries.value.any((e) => e.kind == kind && e.target == target);

  static bool _dirty = false;
  static Future<void>? _pending;

  static void _save() {
    _dirty = true;
    if (!_loaded) return; // written once the saved log is merged in
    _pending ??= Future<void>.delayed(const Duration(milliseconds: 200), () async {
      try {
        while (_dirty) {
          _dirty = false;
          final body = jsonEncode([for (final e in entries.value) e.toJson()]);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(prefsKey, body);
        }
      } catch (e) {
        debugPrint('ActivityLog.save: $e');
      }
      _pending = null;
    });
  }

  /// Settings / tests: forget everything on this phone.
  static Future<void> clear() async {
    entries.value = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(prefsKey);
    } catch (_) {}
  }

  @visibleForTesting
  static void resetForTest() {
    entries.value = const [];
    _loading = null;
    _loaded = false;
    _dirty = false;
    _pending = null;
  }

  /// Writes now (tests; app pause could call it too).
  @visibleForTesting
  static Future<void> flush() async {
    await load();
    _save();
    await _pending;
  }
}
