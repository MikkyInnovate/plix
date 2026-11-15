import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Centralized configuration for Supabase integration.
/// Contains the project URL and publishable key provided for the Plix project.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://vektibfoiwpbsqbjifjm.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_domFKa3HVnKVwzRr5J5SGA_ACGNpTfX',
  );

  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '1078178007294-ihasld6og65b0sa08jlpd92tr6qda277.apps.googleusercontent.com',
  );

  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '1078178007294-tb4kj8n9edmtgvu1leoas6gpn5cc5n1b.apps.googleusercontent.com',
  );

  static SupabaseClient get client => Supabase.instance.client;

  /// Initializes Supabase safely with fallback handling.
  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: publishableKey,
      );
      if (kDebugMode) {
        print('Supabase initialized successfully for Plix ($url)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Supabase initialization warning: $e');
      }
    }
  }
}

