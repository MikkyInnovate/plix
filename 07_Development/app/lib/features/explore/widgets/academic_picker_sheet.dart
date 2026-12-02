import 'package:flutter/material.dart';
import '../../../ui/download_logo.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/catalogue_service.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';

/// Modal bottom sheet allowing a student to pick their:
/// University → Faculty → Department → Level.
class AcademicPickerSheet extends StatefulWidget {
  const AcademicPickerSheet({super.key, required this.session});

  final AppSession session;

  static Future<void> show(BuildContext context, AppSession session) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AcademicPickerSheet(session: session),
    );
  }

  @override
  State<AcademicPickerSheet> createState() => _AcademicPickerSheetState();
}

class _AcademicPickerSheetState extends State<AcademicPickerSheet> {
  int _step = 0; // 0: Uni, 1: Faculty, 2: Dept, 3: Level

  List<PlixUniversity> _unis = [];
  List<PlixFaculty> _faculties = [];
  List<PlixDepartment> _departments = [];

  PlixUniversity? _selectedUni;
  PlixFaculty? _selectedFaculty;
  PlixDepartment? _selectedDept;
  String _selectedLevel = 'Part 3';

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _loading = false;

  static const List<String> _levels = ['100', '200', '300', '400', '500', '600+'];

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.session.chosenLevel;
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim().toLowerCase());
    });
    _initData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() => _loading = true);
    final unis = await CatalogueService.instance.getInstitutions();
    if (!mounted) return;

    PlixUniversity? initialUni;
    final currId = widget.session.chosenInstitutionId;
    final currName = widget.session.chosenUniversity;
    if (unis.isNotEmpty) {
      initialUni = unis.firstWhere(
        (u) => (currId.isNotEmpty && u.id == currId) || u.name == currName,
        orElse: () => unis.firstWhere(
          (u) => u.name.contains('Obafemi Awolowo'),
          orElse: () => unis.first,
        ),
      );
    }

    setState(() {
      _unis = unis;
      _selectedUni = initialUni;
      _loading = false;
    });

    if (initialUni != null && initialUni.id.isNotEmpty) {
      await _loadFacultiesForUni(initialUni.id);
    }
  }

  Future<void> _loadFacultiesForUni(String uniId) async {
    final facs = await CatalogueService.instance.getFaculties(uniId);
    if (!mounted) return;
    PlixFaculty? initialFac;
    if (facs.isNotEmpty) {
      final currFac = widget.session.chosenFaculty;
      initialFac = facs.firstWhere(
        (f) => f.name == currFac || f.id == widget.session.chosenFacultyId,
        orElse: () => facs.first,
      );
    }
    setState(() {
      _faculties = facs;
      _selectedFaculty = initialFac;
    });

    if (initialFac != null && initialFac.id.isNotEmpty) {
      await _loadDepartmentsForFaculty(initialFac.id);
    }
  }

  Future<void> _loadDepartmentsForFaculty(String facultyId) async {
    final depts = await CatalogueService.instance.getDepartments(facultyId);
    if (!mounted) return;
    PlixDepartment? initialDept;
    if (depts.isNotEmpty) {
      final currDept = widget.session.chosenDepartment;
      initialDept = depts.firstWhere(
        (d) => d.name == currDept || d.id == widget.session.chosenDepartmentId,
        orElse: () => depts.first,
      );
    }
    setState(() {
      _departments = depts;
      _selectedDept = initialDept;
    });
  }

  void _onConfirm() {
    HapticFeedback.mediumImpact();
    final uni = _selectedUni;
    final fac = _selectedFaculty;
    final dept = _selectedDept;

    if (uni != null && fac != null && dept != null) {
      widget.session.setAcademicSelection(
        university: uni.name,
        institutionId: uni.id,
        faculty: fac.name,
        facultyId: fac.id,
        department: dept.name,
        departmentId: dept.id,
        level: _selectedLevel,
      );
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: px.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header title & step indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getStepTitle(),
                          style: PlixType.titleLarge.copyWith(
                            color: px.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getStepSubtitle(),
                          style: PlixType.bodySmall.copyWith(
                            color: px.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_step > 0)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _searchCtrl.clear();
                          _step--;
                        });
                      },
                      child: const Text('Back'),
                    ),
                ],
              ),
            ),

            // Search bar (for steps 0, 1, 2)
            if (_step < 3)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search ${_getSearchHint()}...',
                    prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass, size: 20),
                    isDense: true,
                    filled: true,
                    fillColor: dark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

            // Step Content
            Expanded(
              child: _loading
                  ? const Center(child: DownloadLogo(progress: 0, size: 64)) // the Plix logo, filling, while the list loads
                  : _buildStepList(px),
            ),

            // Bottom Confirm Button
            Padding(
              padding: const EdgeInsets.all(20),
              child: ElevatedButton(
                onPressed: _canProceed() ? _handleNextOrConfirm : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA13C98),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                ),
                child: Text(
                  _step == 3 ? 'Save Selection' : 'Next',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStepTitle() {
    switch (_step) {
      case 0:
        return 'Select University';
      case 1:
        return 'Select Faculty';
      case 2:
        return 'Select Department';
      case 3:
        return 'Select Level';
      default:
        return 'Course Details';
    }
  }

  String _getStepSubtitle() {
    switch (_step) {
      case 0:
        return 'Pick your institution';
      case 1:
        return _selectedUni?.name ?? '';
      case 2:
        return _selectedFaculty?.name ?? '';
      case 3:
        return _selectedDept?.name ?? '';
      default:
        return '';
    }
  }

  String _getSearchHint() {
    switch (_step) {
      case 0:
        return 'universities';
      case 1:
        return 'faculties';
      case 2:
        return 'departments';
      default:
        return '';
    }
  }

  bool _canProceed() {
    switch (_step) {
      case 0:
        return _selectedUni != null;
      case 1:
        return _selectedFaculty != null;
      case 2:
        return _selectedDept != null;
      case 3:
        return _selectedLevel.isNotEmpty;
      default:
        return false;
    }
  }

  void _handleNextOrConfirm() async {
    HapticFeedback.selectionClick();
    if (_step < 3) {
      _searchCtrl.clear();
      setState(() => _step++);
    } else {
      _onConfirm();
    }
  }

  Widget _buildStepList(PlixThemeData px) {
    switch (_step) {
      case 0:
        final filtered = _unis.where((u) {
          if (_searchQuery.isEmpty) return true;
          return u.name.toLowerCase().contains(_searchQuery) ||
              u.short.toLowerCase().contains(_searchQuery);
        }).toList();
        return ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final u = filtered[i];
            final isSelected = _selectedUni?.id == u.id || _selectedUni?.name == u.name;
            return ListTile(
              selected: isSelected,
              title: Text(u.name, style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
              subtitle: u.short.isNotEmpty ? Text(u.short) : null,
              trailing: isSelected ? const Icon(PhosphorIconsBold.check, color: Color(0xFFA13C98)) : null,
              onTap: () async {
                setState(() => _selectedUni = u);
                if (u.id.isNotEmpty) {
                  await _loadFacultiesForUni(u.id);
                }
              },
            );
          },
        );

      case 1:
        final filtered = _faculties.where((f) {
          if (_searchQuery.isEmpty) return true;
          return f.name.toLowerCase().contains(_searchQuery);
        }).toList();
        if (filtered.isEmpty) {
          return const Center(child: Text('No faculties found'));
        }
        return ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final f = filtered[i];
            final isSelected = _selectedFaculty?.id == f.id;
            return ListTile(
              selected: isSelected,
              title: Text(f.name, style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
              trailing: isSelected ? const Icon(PhosphorIconsBold.check, color: Color(0xFFA13C98)) : null,
              onTap: () async {
                setState(() => _selectedFaculty = f);
                await _loadDepartmentsForFaculty(f.id);
              },
            );
          },
        );

      case 2:
        final filtered = _departments.where((d) {
          if (_searchQuery.isEmpty) return true;
          return d.name.toLowerCase().contains(_searchQuery);
        }).toList();
        if (filtered.isEmpty) {
          return const Center(child: Text('No departments found'));
        }
        return ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (context, i) {
            final d = filtered[i];
            final isSelected = _selectedDept?.id == d.id;
            return ListTile(
              selected: isSelected,
              title: Text(d.name, style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
              trailing: isSelected ? const Icon(PhosphorIconsBold.check, color: Color(0xFFA13C98)) : null,
              onTap: () {
                setState(() => _selectedDept = d);
              },
            );
          },
        );

      case 3:
        return ListView.builder(
          itemCount: _levels.length,
          itemBuilder: (context, i) {
            final lvl = _levels[i];
            final isSelected = _selectedLevel.contains(lvl);
            return ListTile(
              selected: isSelected,
              title: Text('$lvl Level (Part ${i + 1})', style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
              trailing: isSelected ? const Icon(PhosphorIconsBold.check, color: Color(0xFFA13C98)) : null,
              onTap: () {
                setState(() => _selectedLevel = '$lvl Level');
              },
            );
          },
        );

      default:
        return const SizedBox.shrink();
    }
  }
}
