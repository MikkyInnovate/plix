import 'package:flutter/foundation.dart';

/// Why the sign-in sheet (S05) is showing. FR-ONB-06: publish, back up,
/// report or send. Everything else works as a guest.
enum SignInReason { publish, backup, report, send }

/// The few facts the router needs. Placeholder values until step 2 wires it
/// to drift (document count, onboarding answers) and supabase_flutter (auth,
/// admin role). Notifies listeners so go_router re-runs its redirects.
class AppSession extends ChangeNotifier {
  bool onboardingSeen = false; // S02–S04 answered or skipped (FR-ONB-01)
  int documentCount = 0; // landing rule: Explore until 1 document, then Library (PRD §7)
  bool signedIn = false; // member vs guest (PRD §3)
  bool isAdmin = false; // UI gate only. The server is the control (AC-SEC-02)
  String? pendingLink; // App Link or install referrer waiting (ARCH §2.2 Landing: wins over everything)

  /// The Me tab shows the person's Tag once signed in (FR-PRF-02, AC-PRF-02).
  String? tagEmoji;
  String? tagColour; // one of the 10 Tag colour names
  String? tagHandle;

  void update(void Function(AppSession s) change) {
    change(this);
    notifyListeners();
  }
}
