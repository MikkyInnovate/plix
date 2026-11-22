import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';

/// S42 · Send Sheet (Send document directly to a classmate handle)
class S42SendSheet extends StatefulWidget {
  const S42SendSheet({super.key, required this.session, this.docId, this.resourceId});

  final AppSession session;
  final String? docId;
  final String? resourceId;

  @override
  State<S42SendSheet> createState() => _S42SendSheetState();
}

class _S42SendSheetState extends State<S42SendSheet> {
  final TextEditingController _handleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String? _selectedHandle;

  final List<String> _recents = const [];

  @override
  void dispose() {
    _handleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onSend() {
    final handle = _selectedHandle ?? _handleController.text.trim();
    if (handle.isEmpty) return;

    final formattedHandle = handle.startsWith('@') ? handle : '@$handle';
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sent notes to $formattedHandle!'),
        action: SnackBarAction(label: 'Undo', onPressed: () {}),
      ),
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
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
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

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Send to classmate',
                style: PlixType.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              IconButton(
                icon: Icon(PhosphorIconsRegular.x, color: px.ink),
                onPressed: () => context.pop(),
              ),
            ],
          ),
          Text(
            'Copies this file directly to your classmate’s Library.',
            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
          ),
          const SizedBox(height: 18),

          if (_recents.isNotEmpty) ...[
            Text('Recent', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _recents.map((h) {
                final isSelected = _selectedHandle == h;
                return ChoiceChip(
                  label: Text(h),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedHandle = selected ? h : null;
                      if (selected) _handleController.text = h.replaceAll('@', '');
                    });
                  },
                  selectedColor: px.primaryContainer,
                  labelStyle: TextStyle(
                    color: isSelected ? px.primary : px.ink,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Handle input
          Text('Classmate handle', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
          const SizedBox(height: 6),
          TextField(
            controller: _handleController,
            decoration: InputDecoration(
              prefixText: '@ ',
              prefixStyle: TextStyle(color: px.primary, fontWeight: FontWeight.bold),
              hintText: 'e.g. tolu, kemi',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            onChanged: (val) {
              if (_selectedHandle != null && val != _selectedHandle!.replaceAll('@', '')) {
                setState(() => _selectedHandle = null);
              }
            },
          ),
          const SizedBox(height: 14),

          // Note input
          Text('Personal note (optional)', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: 'e.g. Notes from Dr. Alabi’s lecture today',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: _handleController.text.trim().isNotEmpty || _selectedHandle != null ? _onSend : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: px.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
            ),
            child: const Text('Send notes'),
          ),
        ],
      ),
    );
  }
}
