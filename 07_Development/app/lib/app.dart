import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'annotate/annotate.dart';
import 'core/services/push_service.dart';
import 'core/session.dart';
import 'router/app_router.dart';
import 'ui/ios_type_scale.dart';
import 'ui/plix_app_theme.dart';

class PlixApp extends StatefulWidget {
  const PlixApp({super.key, required this.session});

  final AppSession session;

  @override
  State<PlixApp> createState() => _PlixAppState();
}

class _PlixAppState extends State<PlixApp> {
  late final router = buildRouter(widget.session);

  @override
  void initState() {
    super.initState();
    PushService.attachRouter((route) => router.go(route));
  }

  @override
  void dispose() {
    PushService.detachRouter();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.session.themeMode,
      builder: (context, themeMode, _) => MaterialApp.router(
        title: 'Plix',
        debugShowCheckedModeBanner: false,
        // Wallpaper dynamic colour stays off so the brand stays the brand
        // (Agent_Deliverables P4a). The app is white + neutral greys, Orchid only
        // where the DS puts it (memory: app white, Orchid budget).
        theme: plixAppTheme(Brightness.light),
        darkTheme: plixAppTheme(Brightness.dark),
        themeMode: themeMode, // S62 Appearance
        routerConfig: router,
        builder: (context, child) {
          final scaled = iosTypeScale(context, child!);
          // Review notes from the phone: test builds only (--dart-define=ANNOTATE=true).
          // not on the web: the test bench (device.html) has its own Point mode, and the phone pencil can't save there
          return annotateOn && !kIsWeb
              ? AnnotateLayer(where: () => router.routerDelegate.currentConfiguration.uri.toString(), child: scaled)
              : scaled;
        },
      ),
    );
  }
}

typedef MyApp = PlixApp;

