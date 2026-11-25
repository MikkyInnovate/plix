import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/session.dart';

/// Entry point for Plix.
/// Initializes Supabase with project credentials, then boots PlixApp with reactive AppSession.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  await pdfrxFlutterInitialize(); // PDFium for Scan / Import / Add pages (PdfiumEngine)
  final session = AppSession();
  runApp(PlixApp(session: session));
}
