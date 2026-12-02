import '../../core/config/supabase_config.dart';

/// Someone found by handle on S42: their Tag and university, for the avatar, the row and the chip.
class SendPerson {
  const SendPerson({required this.handle, required this.emoji, required this.colour, required this.university});

  /// Always with the "@".
  final String handle;
  final String emoji;
  final String colour;
  final String university;

  static SendPerson fromRow(Map<String, dynamic> m) => SendPerson(
        handle: '@${HandleLookup.bare((m['handle'] ?? '').toString())}',
        emoji: (m['emoji'] ?? '').toString(),
        colour: (m['avatar_colour'] ?? m['colour_id'] ?? m['color_id'] ?? 'butter').toString(),
        university: (m['university'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is SendPerson && other.handle.toLowerCase() == handle.toLowerCase();

  @override
  int get hashCode => handle.toLowerCase().hashCode;
}

/// Read-only handle search for S42 over `profiles` (the hosted table lets members read handle, emoji, colour and
/// university; `public_profiles` from the migrations isn't on the hosted project). Nothing is written.
abstract final class HandleLookup {
  static final RegExp _notHandle = RegExp(r'[^A-Za-z0-9_]');

  /// What the person typed, as a handle: no "@", only handle characters (send_file's HANDLE rule).
  static String bare(String s) => s.trim().replaceAll('@', '').replaceAll(_notHandle, '');

  /// Handles that start with [query], case-insensitive. Profiles store the handle with and without the "@", so both
  /// are asked for; "_" is a LIKE wildcard, so the prefix is checked again here. Throws when the request fails.
  static Future<List<SendPerson>> search(String query, {String? me, int limit = 8}) async {
    final q = bare(query);
    if (q.isEmpty) return const [];
    final rows = await SupabaseConfig.client
        .from('profiles')
        .select('handle, emoji, avatar_colour, university')
        .or('handle.ilike.$q*,handle.ilike.@$q*')
        .isFilter('deleted_at', null)
        .limit(limit * 2);
    final mine = me == null ? null : bare(me).toLowerCase();
    final seen = <String>{};
    final out = <SendPerson>[];
    for (final r in rows as List) {
      final p = SendPerson.fromRow(r as Map<String, dynamic>);
      final h = p.handle.substring(1).toLowerCase();
      if (h.isEmpty || h == mine || !h.startsWith(q.toLowerCase()) || !seen.add(h)) continue;
      out.add(p);
    }
    out.sort((a, b) {
      // an exact handle first, then shortest (the closest), then A to Z
      final ea = a.handle.substring(1).toLowerCase() == q.toLowerCase(), eb = b.handle.substring(1).toLowerCase() == q.toLowerCase();
      if (ea != eb) return ea ? -1 : 1;
      final l = a.handle.length.compareTo(b.handle.length);
      return l != 0 ? l : a.handle.toLowerCase().compareTo(b.handle.toLowerCase());
    });
    return out.take(limit).toList();
  }
}
