import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/session.dart';

/// Entry point. Keep work before the first frame to a minimum: cold start
/// under 3 s on a 2 GB phone (PRD §6 Performance, AC-NFR-01). Supabase,
/// Firebase and analytics start after the first frame (Technical_Feasibility §9).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = AppSession(); // TODO(step 2): load from drift + supabase_flutter
  runApp(PlixApp(session: session));
}
