import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// T3 · "Helped 5 students" celebratory moment
class T3HelpedMomentDialog extends StatelessWidget {
  const T3HelpedMomentDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: px.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(PhosphorIconsFill.star, size: 44, color: px.primary),
            ),
            const SizedBox(height: 18),
            Text(
              'You helped 5 students!',
              textAlign: TextAlign.center,
              style: PlixType.headlineSmall.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Your notes reached 5 distinct classmates. +1 point awarded on the leaderboard!',
              textAlign: TextAlign.center,
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: px.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('Keep sharing'),
            ),
          ],
        ),
      ),
    );
  }
}

/// T4 · "Top 10 this month" full screen moment
class T4Top10Screen extends StatelessWidget {
  const T4Top10Screen({super.key});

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
              Icon(PhosphorIconsFill.trophy, size: 80, color: Colors.amber),
              const SizedBox(height: 24),
              Text(
                'Top 10 on your campus!',
                textAlign: TextAlign.center,
                style: PlixType.headlineMedium.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'You rank in the top 10 contributors this month. You’ve unlocked the Dog ear app launcher icon!',
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => context.pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
                child: const Text('Awesome'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

