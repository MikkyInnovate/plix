/// Build-time config, passed with --dart-define-from-file=env/dev.json
/// (the env/*.json files are git-ignored). Only the public anon key and URL
/// ever reach the app; the service-role key never does (PRD §6 Security).
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const flavour = String.fromEnvironment('PLIX_ENV', defaultValue: 'dev'); // dev | staging | prod

  static bool get configured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
