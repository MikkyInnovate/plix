import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/models.dart';
import '../config/supabase_config.dart';
import 'document_files.dart';
import 'pdf_engine.dart';
import 'pdf_engine_impl.dart';
import 'r2_upload.dart';

/// What S42 tells the person after [SendService.send]. Maps send_file's `error`.
enum SendOutcome {
  sent, // S43 "Sent to @tolu and 2 others · Unsend"
  nobodyReached, // every handle was refused ("@tolu isn't accepting files")
  dailyLimit, // "You've reached today's sending limit. Try again tomorrow."
  paused, // FR-SND-07 Uphold
  tagRequired,
  signInRequired,
  unavailable, // the public resource was made private or removed
  tooLarge,
  damaged,
  offline, // "Sending needs a connection."
  failed,
}

class SendResult {
  const SendResult(this.outcome, {this.batchId, this.sent = const [], this.notAccepting = const [], this.unknown = const []});

  final SendOutcome outcome;

  /// What Unsend needs.
  final String? batchId;

  /// Handles with "@", told "sent". Never says who got a Request or who blocked the sender (AC-SND-04c, AC-SND-07).
  final List<String> sent;
  final List<String> notAccepting;
  final List<String> unknown;
}

/// One item addressed to me (S16 / S17), read straight from `sends` under RLS (recipient only).
class ReceivedSend {
  const ReceivedSend({
    required this.id,
    required this.kind,
    required this.title,
    required this.pages,
    required this.sizeBytes,
    required this.status,
    required this.createdAt,
    required this.sender,
    this.note,
    this.resourceId,
  });

  final String id;
  final String kind; // doc_copy | resource_ref
  final String title;
  final int pages;
  final int sizeBytes;
  final String status; // request | delivered | saved
  final DateTime createdAt;
  final PlixProfile sender;
  final String? note;
  final String? resourceId;

  PlixSharedItem toItem() => PlixSharedItem(
        id: id,
        title: title,
        sender: sender,
        mb: double.parse((sizeBytes / (1024 * 1024)).toStringAsFixed(1)),
        pages: pages,
        date: createdAt,
        note: note,
        isSaved: status == 'saved',
        isRequest: status == 'request',
        kind: kind,
        resourceId: resourceId,
      );
}

/// A member I blocked (S62 › Blocked handles).
class BlockedSender {
  const BlockedSender({required this.id, required this.profile});
  final String id;
  final PlixProfile profile;
}

/// Send to a handle (FR-SND), on the live backend:
///   send     → (private doc) snapshot → R2 staging → `send_file` · (public resource) `send_file` by id
///   unsend   → `unsend`
///   inbox    → `sends` (RLS: only rows addressed to me, request / delivered / saved)
///   respond  → `respond_request` (accept, decline, block, save, unblock)
///   open     → `get_send_url` RPC (recipient only, a 10-minute signed link)
///   who can send me files → `privacy_settings` (my own row only)
class SendService {
  const SendService({this.engine = const PdfiumEngine()});
  final PdfEngine engine;

  static SupabaseClient get _db => SupabaseConfig.client;
  static bool get _member => _db.auth.currentUser != null && !_db.auth.currentUser!.isAnonymous;

  static String _at(String h) => h.startsWith('@') ? h : '@$h';

  // ---------- sending ----------

  /// Sends a private Library document ([pdfPath], a snapshot is taken first so later edits never reach it,
  /// FR-SND-02) or a public resource ([resourceId], a reference, FR-SND-03) to up to 10 handles.
  Future<SendResult> send({
    required List<String> handles,
    String? note,
    String? pdfPath,
    String? title,
    int? pageCount,
    String? resourceId,
  }) async {
    if (!_member) return const SendResult(SendOutcome.signInRequired);
    final bare = [for (final h in handles) h.replaceAll('@', '')];
    String? snapshot;
    try {
      final Map<String, dynamic> body;
      if (resourceId != null) {
        body = {'kind': 'resource_ref', 'resource_id': resourceId};
      } else {
        final tmp = await DocumentFiles.publishTmp();
        snapshot = '${tmp.path}/send_${DateTime.now().microsecondsSinceEpoch}.pdf';
        await engine.snapshot(pdfPath: pdfPath!, outPath: snapshot);
        if (await File(snapshot).length() > DocLimits.maxFileBytes) return const SendResult(SendOutcome.tooLarge);
        final staged = await R2Upload.stagePdf(File(snapshot));
        body = {'kind': 'doc_copy', 'title': title, 'page_count': pageCount, 'staged_pdf_path': staged};
      }
      final res = await _db.functions.invoke('send_file', body: {
        ...body,
        'recipients': bare,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      });
      return _fromBody(res.data);
    } on FunctionException catch (e) {
      debugPrint('send_file: ${e.status}');
      if (e.status == 401) return const SendResult(SendOutcome.signInRequired);
      return _fromBody(e.details);
    } on SocketException {
      return const SendResult(SendOutcome.offline);
    } on TimeoutException {
      return const SendResult(SendOutcome.offline);
    } catch (e) {
      debugPrint('send failed: ${e.runtimeType}'); // types only: a message can carry a signed link
      return const SendResult(SendOutcome.failed);
    } finally {
      await DocumentFiles.deleteQuietly(snapshot);
    }
  }

  static SendResult _fromBody(dynamic body) {
    if (body is! Map) return const SendResult(SendOutcome.failed);
    final refused = [for (final r in (body['refused'] as List? ?? const [])) r as Map];
    final notAccepting = [for (final r in refused) if (r['reason'] == 'not_accepting') _at('${r['handle']}')];
    final unknown = [for (final r in refused) if (r['reason'] == 'no_such_handle') _at('${r['handle']}')];
    if (body['ok'] == true) {
      return SendResult(
        SendOutcome.sent,
        batchId: body['batch_id'] as String?,
        sent: [for (final h in (body['sent'] as List? ?? const [])) _at('$h')],
        notAccepting: notAccepting,
        unknown: unknown,
      );
    }
    final outcome = switch (body['error']) {
      'nobody_reached' => SendOutcome.nobodyReached,
      'daily_limit' => SendOutcome.dailyLimit,
      'sending_paused' => SendOutcome.paused,
      'tag_required' => SendOutcome.tagRequired,
      'sign_in_required' => SendOutcome.signInRequired,
      'resource_unavailable' => SendOutcome.unavailable,
      'too_large' => SendOutcome.tooLarge,
      'damaged' => SendOutcome.damaged,
      _ => SendOutcome.failed,
    };
    return SendResult(outcome, notAccepting: notAccepting, unknown: unknown);
  }

  /// S43 [Unsend]. Returns the handles that had already saved it (those can't be unsent), or null when it failed.
  Future<List<String>?> unsend(String batchId) async {
    try {
      final res = await _db.functions.invoke('unsend', body: {'batch_id': batchId});
      final data = res.data;
      if (data is Map && data['ok'] == true) return [for (final h in (data['saved_by'] as List? ?? const [])) _at('$h')];
    } catch (e) {
      debugPrint('unsend failed: ${e.runtimeType}');
    }
    return null;
  }

  // ---------- receiving ----------

  /// Requests and delivered/saved items addressed to me, newest first. Empty for guests.
  Future<List<ReceivedSend>> inbox() async {
    if (!_member) return const [];
    final rows = await _db
        .from('sends')
        .select('id, kind, title, page_count, size_bytes, note, status, created_at, resource_id, '
            'sender:profiles!sends_sender_id_fkey(id, handle, emoji, avatar_colour, university)')
        .order('created_at', ascending: false)
        .limit(200);
    return [
      for (final r in rows)
        ReceivedSend(
          id: r['id'] as String,
          kind: (r['kind'] ?? 'doc_copy').toString(),
          title: (r['title'] ?? '').toString(),
          pages: (r['page_count'] as num?)?.toInt() ?? 1,
          sizeBytes: (r['size_bytes'] as num?)?.toInt() ?? 0,
          status: (r['status'] ?? 'request').toString(),
          createdAt: DateTime.tryParse('${r['created_at']}')?.toLocal() ?? DateTime.now(),
          note: r['note'] as String?,
          resourceId: r['resource_id'] as String?,
          sender: _profile(r['sender']),
        ),
    ];
  }

  static PlixProfile _profile(dynamic m) {
    final p = m is Map ? m : const {};
    return PlixProfile(
      id: (p['id'] ?? '').toString(),
      handle: _at((p['handle'] ?? 'someone').toString()),
      emoji: (p['emoji'] ?? '🐝').toString(),
      colorId: (p['avatar_colour'] ?? 'butter').toString(),
      university: (p['university'] ?? '').toString(),
    );
  }

  /// accept · decline · block (S17), save (S16). True when the server took it.
  Future<bool> respond(String sendId, String action) => _respond({'action': action, 'send_id': sendId});

  Future<bool> unblock(String profileId) => _respond({'action': 'unblock', 'profile_id': profileId});

  Future<bool> _respond(Map<String, dynamic> body) async {
    try {
      final res = await _db.functions.invoke('respond_request', body: body);
      return res.data is Map && (res.data as Map)['ok'] == true;
    } catch (e) {
      debugPrint('respond_request failed: ${e.runtimeType}');
      return false;
    }
  }

  /// Downloads a delivered private copy into a new Library document file and records the save (ends Unsend).
  /// Returns the local PDF path, or null when it can't be fetched ("No longer available" / offline).
  Future<String?> saveToLibrary(String sendId, String docId) async {
    final url = await signedUrl(sendId);
    if (url == null) return null;
    final path = await DocumentFiles.docPdfPath(docId);
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await http.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(minutes: 2));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return null;
      }
      await res.pipe(File(path).openWrite());
    } catch (e) {
      debugPrint('save send failed: ${e.runtimeType}');
      await DocumentFiles.deleteDoc(docId);
      return null;
    } finally {
      http.close();
    }
    await respond(sendId, 'save');
    return path;
  }

  /// A 10-minute signed link to a delivered item, for me only. Null when it isn't available any more.
  Future<String?> signedUrl(String sendId) async {
    try {
      final res = await _db.rpc('get_send_url', params: {'p_send': sendId});
      if (res is Map && res['ok'] == true) return res['url'] as String?;
    } catch (e) {
      debugPrint('get_send_url failed: ${e.runtimeType}');
    }
    return null;
  }

  // ---------- settings (S62) ----------

  /// 'anyone' | 'accepted' | 'none'. No row yet means 'anyone' (FR-SND-07 default).
  Future<String> whoCanSend() async {
    if (!_member) return 'anyone';
    final row = await _db.from('privacy_settings').select('who_can_send').eq('profile_id', _db.auth.currentUser!.id).maybeSingle();
    return (row?['who_can_send'] ?? 'anyone').toString();
  }

  Future<void> setWhoCanSend(String value) async {
    await _db.from('privacy_settings').upsert({'profile_id': _db.auth.currentUser!.id, 'who_can_send': value});
  }

  Future<List<BlockedSender>> blocked() async {
    if (!_member) return const [];
    final rows = await _db
        .from('contacts')
        .select('other_id, other:profiles!contacts_other_id_fkey(id, handle, emoji, avatar_colour, university)')
        .eq('state', 'blocked')
        .order('created_at', ascending: false);
    return [for (final r in rows) BlockedSender(id: r['other_id'] as String, profile: _profile(r['other']))];
  }
}
