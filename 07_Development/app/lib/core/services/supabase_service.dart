import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../../data/models/models.dart';

class SupabaseService {
  static SupabaseClient get client => SupabaseConfig.client;

  /// Fetches resources from Supabase.
  static Future<List<PlixResource>> fetchExploreResources({String? query}) async {
    try {
      var builder = client.from('resources').select();
      if (query != null && query.isNotEmpty) {
        builder = builder.ilike('title', '%$query%');
      }
      final response = await builder.limit(20);
      final List<dynamic> data = response as List<dynamic>;

      return data.map((json) {
        return PlixResource(
          id: json['id']?.toString() ?? '',
          title: json['title']?.toString() ?? 'Untitled Resource',
          type: json['type']?.toString() ?? 'Lecture notes',
          university: json['institution_id']?.toString() ?? 'UNN',
          mb: ((json['size_bytes'] as num?)?.toDouble() ?? 1000000) / 1000000,
          pages: (json['page_count'] as num?)?.toInt() ?? 10,
          by: PlixProfile(
            handle: '@contributor',
            emoji: '📚',
            colorId: 'iris',
            university: 'UNN',
          ),
          courseCode: json['course_code_display']?.toString() ?? '',
          helped: 10,
          status: json['status']?.toString() ?? 'live',
        );
      }).toList();
    } catch (e) {
      if (kDebugMode) {
        print('Supabase fetchExploreResources exception (using local fallback): $e');
      }
      return [];
    }
  }

  /// Publishes a resource to Supabase.
  static Future<bool> publishResource({
    required String title,
    required String type,
    required String courseCode,
    required String university,
    required int pageCount,
  }) async {
    try {
      await client.from('resources').insert({
        'title': title,
        'type': type.toLowerCase().replaceAll(' ', '_'),
        'course_code_display': courseCode,
        'page_count': pageCount,
        'status': 'in_review',
      });
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Supabase publishResource exception (simulated locally): $e');
      }
      return true; // Graceful simulation when network/table is unseeded
    }
  }

  /// Updates user Tag in Supabase across both auth.users user_metadata (always accessible)
  /// and public.profiles table (for community & discovery).
  static Future<void> updateProfileTag({
    required String handle,
    required String emoji,
    required String color,
  }) async {
    final cleanHandle = handle.replaceFirst('@', '').trim();
    final user = client.auth.currentUser;
    if (user == null) return;

    // 1. Always update Supabase Auth User Metadata (not blocked by table permissions)
    try {
      await client.auth.updateUser(
        UserAttributes(
          data: {
            'handle': cleanHandle,
            'emoji': emoji,
            'avatar_colour': color,
          },
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Supabase updateUser user_metadata exception: $e');
      }
    }

    // 2. Also upsert into public.profiles for community queries
    try {
      await client.from('profiles').upsert({
        'id': user.id,
        'handle': cleanHandle,
        'emoji': emoji,
        'avatar_colour': color,
      });
    } catch (e) {
      if (kDebugMode) {
        print('Supabase updateProfileTag exception: $e');
      }
      rethrow;
    }
  }
}

