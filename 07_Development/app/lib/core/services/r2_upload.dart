import 'dart:async';
import 'dart:io';

import '../config/supabase_config.dart';

/// The phone → R2 staging upload, shared by Send (and the same steps Publish uses):
///   1. `upload_url` signs a PUT to `staging/<uid>/<uuid>.pdf` (10 minutes)
///   2. the phone PUTs the file straight to R2 (it never passes through an Edge Function)
/// The caller then hands the returned staging path to the Edge Function that consumes it (send_file, publish_resource),
/// which checks it again on R2 and deletes it.
abstract final class R2Upload {
  /// Uploads [file] (a PDF) to staging and returns its path relative to `staging/` (`<uid>/<uuid>.pdf`).
  /// Throws a FunctionException (supabase), HttpException (R2 refused), SocketException or TimeoutException.
  static Future<String> stagePdf(File file, {void Function(double progress)? onProgress}) async {
    final size = await file.length();
    final urls = await SupabaseConfig.client.functions.invoke('upload_url', body: {'size_bytes': size});
    final pdf = (urls.data as Map<String, dynamic>)['pdf'] as Map<String, dynamic>;
    await put(pdf['url'] as String, file, 'application/pdf', onProgress: onProgress);
    return pdf['path'] as String;
  }

  /// PUT [file] to a signed R2 URL. Content-Type is part of the signature, so it must match what was signed.
  static Future<void> put(String url, File file, String contentType, {void Function(double)? onProgress}) async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final length = await file.length();
      final req = await http.putUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.contentTypeHeader, contentType);
      req.contentLength = length;
      var sent = 0;
      await req.addStream(file.openRead().map((chunk) {
        sent += chunk.length;
        onProgress?.call(sent / length);
        return chunk;
      }));
      final res = await req.close().timeout(const Duration(minutes: 2));
      // keep R2's own reason (an XML <Code>) so a failure says why, not just the status
      final body = await res.transform(const SystemEncoding().decoder).join();
      if (res.statusCode != 200) {
        final code = RegExp(r'<Code>([^<]+)</Code>').firstMatch(body)?.group(1) ?? '';
        throw HttpException('R2 upload ${res.statusCode} $code'.trim());
      }
    } finally {
      http.close();
    }
  }
}
