import 'dart:async' show unawaited;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import 'annotate/annotate.dart' show annotateLog;
import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/services/document_files.dart';
import 'core/services/local_notify.dart';
import 'core/services/push_service.dart';
import 'core/session.dart';
import 'features/guide/guide_progress.dart';
import 'features/splash/plix_lockup.dart';
import 'features/splash/s00_launch_screen.dart';
import 'firebase_options.dart';
import 'ui/liquid_logo.dart';
import 'core/services/trash.dart';
import 'features/library/widgets/page_order.dart';

/// Entry point for Plix.
/// Initializes Supabase with project credentials, then boots PlixApp with reactive AppSession.
Future<void> main() async {
  final clock = Stopwatch()..start(); // perf: launch → first frame, in the phone's annotate log
  WidgetsFlutterBinding.ensureInitialized();
  Trash.waitForWrites = (id) => PageOrder.enqueue(id, () async {}); // a delete waits for page writes on that doc
  // upright everywhere (Mikky, 2026-12-01: turned sideways "it's not cool"); the viewer and video player allow sideways
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Web test bench (Point mode): semantics on, so a pointed-at widget has its label in the page, not just canvas pixels.
  if (kIsWeb && const bool.fromEnvironment('ANNOTATE')) SemanticsBinding.instance.ensureSemantics();
  await SupabaseConfig.initialize();
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          .timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Firebase init notice: $e');
    }
  }
  final tSupabase = clock.elapsedMilliseconds;
  // PDFium for Scan / Import / Add pages (PdfiumEngine). Its hooks are set synchronously; the engine's own start (a
  // worker isolate) finishes in the background, and every pdfrx call waits for it, so the first frame doesn't.
  if (kIsWeb) {
    await pdfrxFlutterInitialize();
  } else {
    unawaited(pdfrxFlutterInitialize());
  }
  final session = AppSession();
  await session.loadThemeMode();
  // The first route depends on what's saved on the phone; a stuck read never holds the app up.
  await session.ready.timeout(const Duration(seconds: 3), onTimeout: () {});
  final tSession = clock.elapsedMilliseconds;
  // The saved school id must match the school name (a stale id loaded another school's courses). It's a network
  // check, so it no longer holds the first frame (it used to wait up to 1.5 s): it runs alongside what's below, and if
  // it does fix the id, Explore reloads its courses on the session change.
  unawaited(session.repairInstitutionId());
  // the first-time guide (How Plix works card and tips): what's done so far, with what the session already shows ticked
  await GuideProgress.instance.load().timeout(const Duration(milliseconds: 500), onTimeout: () {}).then((_) => GuideProgress.instance.attach(session));
  // Cold start: a returning student gets the launch moment (S00) over the app; a first run gets S01 from the router.
  // Either way the symbol and the lockup are loaded first, so Flutter's first frame matches the iOS launch screen.
  final launch = session.needsOnboarding ? null : PlixLaunch.warmUp(session);
  await Future.wait([PlixSymbol.precache(), PlixLockup.precache()]).timeout(const Duration(milliseconds: 400), onTimeout: () => const []);
  final app = PlixApp(session: session);
  final root = launch == null ? app : PlixLaunch(ready: launch, themeMode: session.themeMode.value, child: app);
  final tRunApp = clock.elapsedMilliseconds;
  runApp(kIsWeb ? _BenchInsets(child: root) : root);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    annotateLog('perf launch→first frame ${clock.elapsedMilliseconds} ms '
        '(supabase $tSupabase, session ready $tSession, runApp $tRunApp)');
  });
  // Local & live push notifications: set up listeners without asking permission at launch (FR-NOT-01).
  LocalNotify.init();
  unawaited(PushService.init());
  // Temp caches (previews, share copies), well after launch so it never competes with the first screens.
  if (!kIsWeb) Future<void>.delayed(const Duration(seconds: 20), DocumentFiles.sweepTemp);
}


/// Web test bench (device.html?app=real loads the app with ?device=iphone18pro|iphone18promax): a browser reports no
/// notch or home bar, so the app would draw into the frame's corners. Give it the iPhone's real safe areas instead.
class _BenchInsets extends StatelessWidget {
  const _BenchInsets({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final device = Uri.base.queryParameters['device'] ?? '';
    if (!device.startsWith('iphone')) return child;
    final mq = MediaQuery.of(context);
    const insets = EdgeInsets.only(top: 62, bottom: 34); // iPhone 17/18 Pro: Dynamic Island status bar, home indicator
    return MediaQuery(
      data: mq.copyWith(padding: insets, viewPadding: insets),
      child: child,
    );
  }
}
