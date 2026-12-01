import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/library_store.dart';
import '../../core/session.dart';

/// The five things the first-time guide asks a student to try (09_Launch/picks/onboarding-guide.html, version C,
/// Mikky's pick). Each ticks itself the first time the student really does it, never from a tap on the card.
enum GuideStep { search, open, scanned, publish, helped }

/// The places with a one-time tip: shown the first time the student reaches each one.
enum GuidePlace { explore, scan, library, top }

/// Tap-to-go for the card's steps that live outside Explore. The shell registers [openScan] (the Scan menu).
abstract final class GuideNav {
  static VoidCallback? openScan;
}

/// What the student has done of the guide, on this phone. Version C · Tips in place: a "How Plix works" card on Explore
/// ticks off [GuideStep]s as they happen, and each [GuidePlace] shows its tip once.
///
/// Nothing shows until [load] has run (main does it at launch). Widget tests never call it, so the card and the tips
/// stay out of every other screen's tests; marks made before then are kept in memory and merged on [load].
class GuideProgress extends ChangeNotifier {
  GuideProgress._();

  /// A fresh, unloaded instance for tests.
  @visibleForTesting
  GuideProgress.forTest();

  static final GuideProgress instance = GuideProgress._();

  static const _kDone = 'guide_done';
  static const _kSeen = 'guide_tips_seen';
  static const _kHidden = 'guide_hidden';
  static const _kCheered = 'guide_cheered';

  bool _loaded = false;
  bool _hidden = false;
  final Set<GuideStep> _done = {};
  final Set<GuidePlace> _seen = {};

  /// Done steps the card has already made a moment of (the row's pop and the "Nice" banner). A step done somewhere
  /// else waits here until Explore shows, then gets its moment.
  final Set<GuideStep> _cheered = {};
  AppSession? _session;

  /// All five done and the finish moment has played (the confetti plays once, ever).
  bool get celebrated => allDone && _cheered.containsAll(GuideStep.values);

  /// Done steps still waiting for their moment, in the card's order.
  List<GuideStep> get uncheered => [for (final s in GuideStep.values) if (_done.contains(s) && !_cheered.contains(s)) s];

  bool get loaded => _loaded;
  int get doneCount => _done.length;
  bool get allDone => _done.length == GuideStep.values.length;
  bool isDone(GuideStep step) => _done.contains(step);
  bool hasSeen(GuidePlace place) => _seen.contains(place);

  /// Hidden with "Hide this" or put away with "Done" after all five.
  bool get hidden => _hidden;

  /// The card on Explore: until it's put away. When all five are done it stays for its "Done".
  /// Off: Mikky kept only the sign-up tutorial (2026-12-01). The card and tips stay in the code, switched off here.
  static const bool cardAndTipsEnabled = false;

  bool get showCard => cardAndTipsEnabled && _loaded && !_hidden;

  /// Tips are for people still learning Plix: not once all five are done.
  bool get tipsOn => cardAndTipsEnabled && _loaded && !allDone;

  /// Whether [place]'s tip should show now (it hasn't been seen yet).
  bool wantsTip(GuidePlace place) => tipsOn && !_seen.contains(place);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _done.addAll(_parse(prefs.getStringList(_kDone), GuideStep.values));
      _seen.addAll(_parse(prefs.getStringList(_kSeen), GuidePlace.values));
      _hidden = prefs.getBool(_kHidden) ?? false;
      final cheered = prefs.getStringList(_kCheered);
      // a phone from before the moments: what it had done is old news, not a burst of banners
      _cheered.addAll(cheered == null ? _parse(prefs.getStringList(_kDone), GuideStep.values) : _parse(cheered, GuideStep.values));
    } catch (_) {}
    _loaded = true;
    _save();
    notifyListeners();
  }

  /// Ticks what [session] already shows (a saved document, a published one, someone helped, a note opened), now and
  /// whenever it changes. An existing student starts with what they've done ticked; one who has done it all never
  /// sees the card.
  void attach(AppSession session) {
    _session?.removeListener(_sync);
    _session = session;
    session.addListener(_sync);
    final before = _hidden;
    final had = {..._done};
    _sync();
    // what the session already showed at launch is history, not a moment
    _cheered.addAll(_done.difference(had));
    if (allDone && !before && !_hidden) {
      _hidden = true; // finished before the guide existed: no card, no confetti
      _save();
      notifyListeners();
    }
  }

  void _sync() {
    final s = _session;
    if (s == null) return;
    final own = s.documents.where(LibraryStore.isOwn);
    final ticks = <GuideStep>{
      if (own.isNotEmpty) GuideStep.scanned,
      if (own.any((d) => d.status != null && d.status != 'private')) GuideStep.publish,
      if (s.helpedCount > 0) GuideStep.helped,
      if (s.downloadedResources.isNotEmpty || s.savedResources.isNotEmpty) GuideStep.open,
    };
    if (_done.containsAll(ticks)) return;
    _done.addAll(ticks);
    _save();
    notifyListeners();
  }

  void markDone(GuideStep step) {
    if (!_done.add(step)) return;
    _save();
    notifyListeners();
  }

  /// The card has made its moment of [steps].
  void cheer(Iterable<GuideStep> steps) {
    final before = _cheered.length;
    _cheered.addAll(steps.where(_done.contains));
    if (_cheered.length != before) _save();
  }

  void seenTip(GuidePlace place) {
    if (!_seen.add(place)) return;
    _save();
    notifyListeners();
  }

  /// "Hide this", or "Done" once all five are ticked.
  void hide() {
    if (_hidden) return;
    _hidden = true;
    _save();
    notifyListeners();
  }

  /// Undo of "Hide this".
  void unhide() {
    if (!_hidden) return;
    _hidden = false;
    _save();
    notifyListeners();
  }

  /// Test builds (Settings → Replay guide): start the guide again. What the session shows is ticked again at once.
  Future<void> reset() async {
    _done.clear();
    _seen.clear();
    _cheered.clear();
    _hidden = false;
    _sync();
    _save();
    notifyListeners();
  }

  void _save() {
    if (!_loaded) return; // before load: memory only, so a test never writes the phone's guide
    final done = [for (final s in _done) s.name];
    final seen = [for (final p in _seen) p.name];
    final hidden = _hidden;
    final cheered = [for (final s in _cheered) s.name];
    SharedPreferences.getInstance().then((p) async {
      await p.setStringList(_kDone, done);
      await p.setStringList(_kSeen, seen);
      await p.setBool(_kHidden, hidden);
      await p.setStringList(_kCheered, cheered);
    }).catchError((_) {});
  }

  static Iterable<T> _parse<T extends Enum>(List<String>? names, List<T> values) {
    final byName = values.asNameMap();
    return (names ?? const <String>[]).map((n) => byName[n]).whereType<T>();
  }
}
