import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../config/supabase_config.dart';

/// Service for resolving, downloading, and caching live study materials
/// (PDFs and documents) securely from Cloudflare R2 via Supabase RPC.
class MaterialDownloadService {
  /// Gets the local file for a material if already downloaded/cached.
  static Future<File?> getCachedFile(String resourceId) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final materialsDir = Directory('${dir.path}/materials');
      if (!materialsDir.existsSync()) {
        materialsDir.createSync(recursive: true);
      }
      final file = File('${materialsDir.path}/$resourceId.pdf');
      if (file.existsSync() && file.lengthSync() > 0) {
        return file;
      }
    } catch (e) {
      debugPrint('Error checking cached file: $e');
    }
    return null;
  }

  static bool _isValidUuid(String str) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(str);
  }

  /// Fetches presigned signed R2 download URL and metadata from Supabase.
  static Future<Map<String, dynamic>?> getDownloadInfo(String resourceId) async {
    if (!_isValidUuid(resourceId)) {
      debugPrint('MaterialDownloadService: resourceId "$resourceId" is not a UUID, skipping Supabase RPC');
      return null;
    }
    try {
      final res = await SupabaseConfig.client.rpc(
        'get_resource_url',
        params: {'p_resource_id': resourceId},
      );
      if (res is Map<String, dynamic> && res['ok'] == true) {
        return res;
      }
    } catch (e) {
      debugPrint('Error fetching signed URL from Supabase: $e');
    }
    return null;
  }

  /// Downloads the material file from R2 via the signed URL and caches it locally.
  static Future<File?> downloadMaterial(
    String resourceId, {
    void Function(double progress)? onProgress,
  }) async {
    // 1. Return cached file if available
    final existing = await getCachedFile(resourceId);
    if (existing != null) {
      onProgress?.call(1.0);
      return existing;
    }

    // 2. Fetch presigned signed URL
    final info = await getDownloadInfo(resourceId);
    if (info == null || info['url'] == null) {
      throw Exception('Failed to obtain download URL for material');
    }

    final downloadUrl = info['url'] as String;

    // 3. Download bytes to local app storage
    final dir = await getApplicationDocumentsDirectory();
    final materialsDir = Directory('${dir.path}/materials');
    if (!materialsDir.existsSync()) {
      materialsDir.createSync(recursive: true);
    }
    final targetFile = File('${materialsDir.path}/$resourceId.pdf');

    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(downloadUrl));
      final response = await request.close();

      if (response.statusCode != 200) {
        throw Exception('Download failed with status ${response.statusCode}');
      }

      final contentLength = response.contentLength;
      final sink = targetFile.openWrite();
      int downloadedBytes = 0;

      await for (final chunk in response) {
        sink.add(chunk);
        downloadedBytes += chunk.length;
        if (contentLength > 0 && onProgress != null) {
          onProgress(downloadedBytes / contentLength);
        }
      }

      await sink.flush();
      await sink.close();

      return targetFile;
    } catch (e) {
      if (targetFile.existsSync()) {
        try {
          targetFile.deleteSync();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }
}

