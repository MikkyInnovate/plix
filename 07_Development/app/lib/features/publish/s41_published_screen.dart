import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S41 · Published Confirmation Screen
class S41PublishedScreen extends StatelessWidget {
  const S41PublishedScreen({super.key, required this.session, required this.resourceId});

  final AppSession session;
  final String resourceId;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // Celebration Icon
              Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: px.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(PhosphorIconsFill.checkCircle, size: 54, color: px.primary),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Published to community',
                textAlign: TextAlign.center,
                style: PlixType.headlineMedium.copyWith(color: px.ink, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'Your notes are now available in Explore. When classmates open and study your notes, you earn points on the campus leaderboard.',
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 32),

              // Earned Peek App Icon moment card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: px.cardBg,
                  borderRadius: BorderRadius.circular(PlixRadius.card),
                  border: Border.all(color: px.primary.withValues(alpha: 0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: px.primary.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/app_icons/app-icon-peek.jpg',
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 50,
                          height: 50,
                          color: px.primaryContainer,
                          child: Icon(PhosphorIconsRegular.sparkle, color: px.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'App Icon Earned: Peek',
                                style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 6),
                              Icon(PhosphorIconsFill.sparkle, color: Colors.amber, size: 16),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'You published your first notes to the library.',
                            style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              ElevatedButton.icon(
                onPressed: () => context.go(R.s60),
                icon: const Icon(PhosphorIconsRegular.user, size: 20),
                label: Text(
                  'View in My publications',
                  style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                  elevation: 0,
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go(R.s10),
                child: Text(
                  'Done',
                  style: TextStyle(color: px.inkMuted, fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

