import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S63 · Delete Account Screen
class S63DeleteAccountScreen extends StatefulWidget {
  const S63DeleteAccountScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S63DeleteAccountScreen> createState() => _S63DeleteAccountScreenState();
}

class _S63DeleteAccountScreenState extends State<S63DeleteAccountScreen> {
  final TextEditingController _confirmController = TextEditingController();
  bool _deleting = false;

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  void _onDelete() {
    setState(() => _deleting = true);
    widget.session.signOut();
    context.go(R.s01);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your account has been deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final userHandle = widget.session.tagHandle ?? '@student';
    final isConfirmed = _confirmController.text.trim() == userHandle || _confirmController.text.trim() == userHandle.replaceAll('@', '');

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Delete account', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(PhosphorIconsRegular.warningOctagon, size: 54, color: Colors.red[700]),
              const SizedBox(height: 16),
              Text(
                'Are you sure you want to delete your account?',
                textAlign: TextAlign.center,
                style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'This will free your handle $userHandle and remove your points. Notes you published or sent to classmates remain preserved in their Library.',
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 28),

              Text(
                'Type your handle $userHandle to confirm:',
                style: PlixType.bodySmall.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmController,
                decoration: InputDecoration(
                  hintText: userHandle,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixRadius.small)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const Spacer(),

              ElevatedButton(
                onPressed: isConfirmed && !_deleting ? _onDelete : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[700],
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: px.surfaceContainerLow,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
                child: const Text('Permanently delete account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

