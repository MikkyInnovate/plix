import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S34 · Report Sheet
class S34ReportSheet extends StatefulWidget {
  const S34ReportSheet({super.key, required this.session, required this.resourceId});

  final AppSession session;
  final String resourceId;

  @override
  State<S34ReportSheet> createState() => _S34ReportSheetState();
}

class _S34ReportSheetState extends State<S34ReportSheet> {
  String? _selectedReason;
  final TextEditingController _noteController = TextEditingController();

  final List<String> _reasons = const [
    'Sold or copyrighted material',
    'Personal phone number or identity',
    'Wrong course details or university',
    'Unreadable or blurry scans',
    'Inappropriate content',
    'Duplicate of existing file',
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submitReport() {
    if (_selectedReason == null) return;
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report submitted. We will review this file.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: px.inkMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Report this resource',
            style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Select the reason this file shouldn’t be in the library.',
            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
          ),
          const SizedBox(height: 16),

          RadioGroup<String>(
            groupValue: _selectedReason,
            onChanged: (val) => setState(() => _selectedReason = val ?? _reasons.first),
            child: Column(
              children: _reasons.map((r) {
                return RadioListTile<String>(
                  title: Text(r, style: PlixType.bodyMedium),
                  value: r,
                  activeColor: px.primary,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: 'Additional details (optional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 20),

          ElevatedButton(
            onPressed: _selectedReason != null ? _submitReport : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: px.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
            ),
            child: const Text('Submit report'),
          ),
        ],
      ),
    );
  }
}
