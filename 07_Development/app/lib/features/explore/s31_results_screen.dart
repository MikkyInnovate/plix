import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';
import '../../data/models/models.dart';
import 'widgets/plix_material_card.dart';

/// S31 · Search Results (matching Image 5 from prototype).
class S31ResultsScreen extends StatefulWidget {
  const S31ResultsScreen({
    super.key,
    required this.session,
    this.initialQuery = 'MTH 101',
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

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _controller = TextEditingController(text: _query);
    _controller.addListener(() {
      setState(() {
        _query = _controller.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

    // Search results tailored for MTH 101 per Image 5
    final List<PlixResource> directResults = [
      PlixResource(
        id: 'mth101-summary',
        title: 'MTH 101 sets and logic summary',
        type: 'Study materials',
        university: 'UNILAG',
        mb: 1.2,
        pages: 4,
        by: MockData.people['ade']!,
        courseCode: 'MTH 101',
        helped: 312,
        subject: 'Mathematics',
      ),
    ];

    final List<PlixResource> otherSchoolResults = [
      PlixResource(
        id: 'r1',
        title: 'MTH 101 past questions 2015–2023',
        type: 'Past questions',
        university: 'UNILAG',
        mb: 2.1,
        pages: 18,
        by: MockData.people['tolu']!,
        courseCode: 'MTH 101',
        helped: 312,
        subject: 'Mathematics',
      ),
      PlixResource(
        id: 'mth101-notes',
        title: 'MTH 101 lecture notes, weeks 1–6',
        type: 'Lecture notes',
        university: 'University of Ghana',
        mb: 3.4,
        pages: 34,
        by: MockData.people['kwame']!,
        courseCode: 'MTH 101',
        helped: 120,
        subject: 'Mathematics',
      ),
      PlixResource(
        id: 'r14',
        title: 'MTH 101 tutorial sheet 3 solutions',
        type: 'Lecture notes',
        university: 'UNILAG',
        mb: 0.8,
        pages: 6,
        by: MockData.people['tolu']!,
        courseCode: 'MTH 101',
        helped: 84,
        subject: 'Mathematics',
      ),
      PlixResource(
        id: 'mth101-pq2',
        title: 'MTH 101 past questions 2019–2023',
        type: 'Past questions',
        university: 'OAU',
        mb: 1.8,
        pages: 15,
        by: MockData.people['kemi']!,
        courseCode: 'MTH 101',
        helped: 190,
        subject: 'Mathematics',
      ),
      PlixResource(
        id: 'r6',
        title: 'MTH 102 calculus worked examples',
        type: 'Lecture notes',
        university: 'University of Ghana',
        mb: 3.0,
        pages: 26,
        by: MockData.people['kwame']!,
        courseCode: 'MTH 102',
        helped: 155,
        subject: 'Mathematics',
      ),
    ];

    final totalCount = directResults.length + otherSchoolResults.length;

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
              Icon(PhosphorIconsRegular.magnifyingGlass, color: const Color(0xFF767676), size: 20),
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
          children: [
            // Filter pills row: Type ⌵, Course ⌵, Year ⌵
            Row(
              children: [
                _buildFilterPill('Type', _selectedType, ['Lecture notes', 'Past questions', 'Study materials'], (v) => setState(() => _selectedType = v)),
                const SizedBox(width: 8),
                _buildFilterPill('Course', _selectedCourse, ['MTH 101', 'STA 301', 'CSC 301', 'ECO 301'], (v) => setState(() => _selectedCourse = v)),
                const SizedBox(width: 8),
                _buildFilterPill('Year', _selectedYear, ['2026', '2025', '2024', '2023'], (v) => setState(() => _selectedYear = v)),
              ],
            ),
            const SizedBox(height: 14),

            // Results count: "6 results"
            Text(
              '$totalCount results',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: px.inkMuted,
              ),
            ),
            const SizedBox(height: 14),

            // Top results
            ...directResults.map(
              (res) => PlixMaterialCard(
                resource: res,
                onTap: () => context.push('/explore/r/${res.id}'),
              ),
            ),

            const SizedBox(height: 12),
            // "From other schools" header
            Text(
              'From other schools',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: px.inkMuted,
              ),
            ),
            const SizedBox(height: 14),

            // From other schools items
            ...otherSchoolResults.map(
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
                fontSize: 14,
                fontWeight: isFiltered ? FontWeight.w700 : FontWeight.w500,
                color: isFiltered ? const Color(0xFFB04FA8) : const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              PhosphorIconsRegular.caretDown,
              size: 14,
              color: isFiltered ? const Color(0xFFB04FA8) : const Color(0xFF5C5C5C),
            ),
          ],
        ),
      ),
    );
  }
}
