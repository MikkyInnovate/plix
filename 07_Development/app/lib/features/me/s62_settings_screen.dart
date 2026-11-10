import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S62 · Settings Screen
class S62SettingsScreen extends StatefulWidget {
  const S62SettingsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S62SettingsScreen> createState() => _S62SettingsScreenState();
}

class _S62SettingsScreenState extends State<S62SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _wifiOnlySync = true;
  String _selectedIconId = 'peek';

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final icons = widget.session.earnedIcons;

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Settings', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Section: Earned App Icons
            Text('App Icon', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              'Earn new app launcher icons by helping classmates and building your notebooks.',
              style: PlixType.bodySmall.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 14),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.85,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: icons.length,
              itemBuilder: (context, index) {
                final icon = icons[index];
                final isEarned = icon['earned'] as bool? ?? false;
                final isSelected = _selectedIconId == icon['id'];

                return GestureDetector(
                  onTap: isEarned
                      ? () {
                          setState(() => _selectedIconId = icon['id'] as String);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Set app launcher icon to ${icon['name']}')),
                          );
                        }
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${icon['name']}: ${icon['description']}')),
                          );
                        },
                  child: Container(
                    decoration: BoxDecoration(
                      color: px.cardBg,
                      borderRadius: BorderRadius.circular(PlixRadius.card),
                      border: Border.all(
                        color: isSelected ? px.primary : px.hairline,
                        width: isSelected ? 2.0 : 1.0,
                      ),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: isEarned ? 1.0 : 0.4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              icon['icon'] as String,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 44,
                                height: 44,
                                color: px.primaryContainer,
                                child: Icon(PhosphorIconsRegular.sparkle, color: px.primary),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          icon['name'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isEarned ? px.ink : px.inkMuted,
                          ),
                        ),
                        if (!isEarned)
                          Icon(PhosphorIconsRegular.lockSimple, size: 12, color: px.inkMuted),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // Section: Interests
            Text('Interests', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: px.cardBg,
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: Border.all(color: px.hairline),
              ),
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Studying'),
                    subtitle: Text(widget.session.chosenSubjects.join(', ')),
                    trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                    onTap: () => context.push('/onboarding/studying?edit=1'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Looking for'),
                    subtitle: Text(widget.session.chosenLookingFor.join(', ')),
                    trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                    onTap: () => context.push('/onboarding/looking-for?edit=1'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('University'),
                    subtitle: Text(widget.session.chosenUniversity),
                    trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                    onTap: () => context.push('/onboarding/university?edit=1'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Section: Backup & Sync
            Text('Backup & Storage', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: px.cardBg,
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: Border.all(color: px.hairline),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Back up on Wi-Fi only'),
                    subtitle: const Text('Save mobile data when uploading scans'),
                    value: _wifiOnlySync,
                    onChanged: (v) => setState(() => _wifiOnlySync = v),
                    activeColor: px.primary,
                    activeThumbColor: px.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Section: Notifications
            Text('Notifications', style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: px.cardBg,
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: Border.all(color: px.hairline),
              ),
              child: SwitchListTile(
                title: const Text('File & community alerts'),
                subtitle: const Text('Get notified when classmates share notes or your posts go live'),
                value: _notificationsEnabled,
                onChanged: (v) => setState(() => _notificationsEnabled = v),
                activeColor: px.primary,
                activeThumbColor: px.primary,
              ),
            ),
            const SizedBox(height: 28),

            // No AI Guarantee card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: px.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: Border.all(color: px.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(PhosphorIconsRegular.shieldCheck, color: px.primary, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Human notes, No AI', style: PlixType.titleSmall.copyWith(color: px.primary, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          'Plix is purely authentic student notes and genuine community sharing.',
                          style: PlixType.bodySmall.copyWith(color: px.ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Delete Account button
            Center(
              child: TextButton(
                onPressed: () => context.push(R.s63),
                child: Text('Delete account', style: TextStyle(color: Colors.red[700])),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
