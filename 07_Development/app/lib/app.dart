import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'core/session.dart';
import 'router/app_router.dart';

class PlixApp extends StatefulWidget {
  const PlixApp({super.key, required this.session});

  final AppSession session;

  @override
  State<PlixApp> createState() => _PlixAppState();
}

class _PlixAppState extends State<PlixApp> {
  late final router = buildRouter(widget.session);

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Plix',
      debugShowCheckedModeBanner: false,
      // Wallpaper dynamic colour stays off so the brand stays the brand
      // (Agent_Deliverables P4a). The app is white + neutral greys, Orchid only
      // where the DS puts it (memory: app white, Orchid budget).
      theme: plixTheme(Brightness.light),
      darkTheme: plixTheme(Brightness.dark),
      routerConfig: router,
    );
  }
}

typedef MyApp = PlixApp;

