import 'config/supabase_config.dart';

/// Build-time config and environment definitions.
abstract final class Env {
  static const String supabaseUrl = SupabaseConfig.url;
  static const String supabasePublishableKey = SupabaseConfig.publishableKey;
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const String flavour = String.fromEnvironment('PLIX_ENV', defaultValue: 'dev');

  static bool get configured => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
