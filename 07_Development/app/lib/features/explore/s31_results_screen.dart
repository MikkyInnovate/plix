import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../data/models/models.dart';
import 'widgets/plix_material_card.dart';

/// S31 · Search Results.
/// Searches live granted resources and catalogue courses matching the query.
class S31ResultsScreen extends StatefulWidget {
  const S31ResultsScreen({
    super.key,
    required this.session,
    this.initialQuery = '',
  });

  final AppSession session;
  final String initialQuery;

  @override
  State<S31ResultsScreen> createState() => _S31ResultsScreenState();
}

class _S31ResultsScreenState extends State<S31ResultsScreen> {
  late final TextEditingController _controller;
  String _query = '';
  String? _selectedType;
  String? _selectedCourse;
  String? _selectedYear;

  List<PlixResource> _liveResults = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _controller = TextEditingController(text: _query);
    _controller.addListener(() {
      final text = _controller.text.trim();
      if (text != _query) {
        setState(() => _query = text);
        _performSearch();
      }
    });
    _performSearch();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    setState(() => _loading = true);
    try {
      var query = SupabaseConfig.client
          .from('resources')
          .select('id, title, type, course_code_display, page_count, size_bytes, thumb_path, published_at')
          .eq('status', 'live')
          .eq('permission', 'granted');

      if (_query.isNotEmpty) {
        query = query.ilike('title', '%$_query%');
      }

      final res = await query.limit(20);
      final list = (res as List).map((row) {
        final r = row as Map<String, dynamic>;
        return PlixResource(
          id: r['id'] as String? ?? '',
          title: r['title'] as String? ?? 'Study Document',
          type: r['type'] as String? ?? 'past_questions',
          university: widget.session.chosenUniversity,
          mb: ((r['size_bytes'] as int? ?? 1048576) / (1024 * 1024)),
          pages: r['page_count'] as int? ?? 1,
          by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
          courseCode: r['course_code_display'] as String? ?? '',
          status: 'live',
        );
      }).toList();

      if (mounted) {
        setState(() {
          _liveResults = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _liveResults = [];
          _loading = false;
        });
      }
    }
  }

  void _showFilterMenu(String title, List<String> options, String? selected, ValueChanged<String?> onSelect) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text(title, style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
              ),
              const Divider(),
              ListTile(
                title: const Text('All'),
                trailing: selected == null ? const Icon(Icons.check, color: Color(0xFFB04FA8)) : null,
                onTap: () {
                  onSelect(null);
                  Navigator.pop(ctx);
                },
              ),
              ...options.map(
                (opt) => ListTile(
                  title: Text(opt),
                  trailing: selected == opt ? const Icon(Icons.check, color: Color(0xFFB04FA8)) : null,
                  onTap: () {
                    onSelect(opt);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Container(
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(PlixRadius.card),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const Icon(PhosphorIconsRegular.magnifyingGlass, color: Color(0xFF767676), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _controller,
                  autofocus: false,
                  style: TextStyle(fontSize: 16, color: px.ink, fontWeight: FontWeight.w500),
                  decoration: const InputDecoration(
                    hintText: 'Course code or topic',
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                GestureDetector(
                  onTap: () => _controller.clear(),
                  child: Icon(PhosphorIconsRegular.x, color: px.inkMuted, size: 20),
                ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
                children: [
                  // Filter pills row: Type ⌵, Course ⌵, Year ⌵
                  Row(
                    children: [
                      _buildFilterPill('Type', _selectedType, ['Lecture notes', 'Past questions', 'Study materials'], (v) => setState(() => _selectedType = v)),
                      const SizedBox(width: 8),
                      _buildFilterPill('Course', _selectedCourse, ['MTH 101', 'STA 301', 'CSC 301', 'EEE 301'], (v) => setState(() => _selectedCourse = v)),
                      const SizedBox(width: 8),
                      _buildFilterPill('Year', _selectedYear, ['2026', '2025', '2024', '2023'], (v) => setState(() => _selectedYear = v)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Text(
                    '${_liveResults.length} results',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: px.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_liveResults.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Column(
                          children: [
                            SvgPicture.asset(
                              'assets/images/illustrations/s03-looking-for.svg',
                              width: 110,
                              height: 110,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _query.isNotEmpty ? 'No results found for "$_query"' : 'No public files yet',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: px.ink),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Files from verified sources will appear here as soon as permissions are granted.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: px.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._liveResults.map(
                      (res) => PlixMaterialCard(
                        resource: res,
                        onTap: () => context.push('/explore/r/${res.id}'),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _buildFilterPill(
    String label,
    String? selected,
    List<String> options,
    ValueChanged<String?> onSelect,
  ) {
    final displayText = selected ?? label;
    final isFiltered = selected != null;

    return GestureDetector(
      onTap: () => _showFilterMenu(label, options, selected, onSelect),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isFiltered ? const Color(0xFFB04FA8) : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isFiltered ? FontWeight.w700 : FontWeight.w500,
                color: isFiltered ? const Color(0xFFB04FA8) : const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              PhosphorIconsRegular.caretDown,
              size: 14,
              color: isFiltered ? const Color(0xFFB04FA8) : const Color(0xFF767676),
            ),
          ],
        ),
      ),
    );
  }
}
