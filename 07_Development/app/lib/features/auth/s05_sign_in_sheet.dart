import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../router/routes.dart';

/// S05 · Sign In Bottom Sheet
/// Supports reasons: publish · backup · report · send
class S05SignInSheet extends StatefulWidget {
  const S05SignInSheet({super.key, required this.session, this.reason = SignInReason.publish});

  final AppSession session;
  final SignInReason reason;

  @override
  State<S05SignInSheet> createState() => _S05SignInSheetState();
}

class _S05SignInSheetState extends State<S05SignInSheet> {
  bool _loading = false;
  String? _error;

  String get _title {
    switch (widget.reason) {
      case SignInReason.publish:
        return 'Sign in to publish';
      case SignInReason.backup:
        return 'Sign in to back up';
      case SignInReason.report:
        return 'Sign in to report';
      case SignInReason.send:
        return 'Sign in to send';
    }
  }

  String get _body {
    switch (widget.reason) {
      case SignInReason.publish:
        return 'Your Tag goes on what you share, and you earn points when it helps classmates.';
      case SignInReason.backup:
        return 'Your notebooks sync across your devices and stay safe if you lose your phone.';
      case SignInReason.report:
        return 'Reporting keeps the community notes accurate, complete and safe for everyone.';
      case SignInReason.send:
        return 'Send notes directly to your classmates’ Tags without leaving the app.';
    }
  }

  String get _artFile {
    switch (widget.reason) {
      case SignInReason.publish:
        return 'assets/images/illustrations/s05-reason-publish.svg';
      case SignInReason.backup:
        return 'assets/images/illustrations/s05-reason-backup.svg';
      case SignInReason.report:
        return 'assets/images/illustrations/s05-reason-report.svg';
      case SignInReason.send:
        return 'assets/images/illustrations/s05-reason-send.svg';
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Attempt Supabase Google OAuth if configured, or simulate seamless sign-in
      try {
        await SupabaseConfig.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: 'app.useplix://login-callback',
        );
      } catch (e) {
        // Fallback demo sign-in for prototyping
        widget.session.update((s) {
          s.setTag(emoji: '🦒', colour: 'apricot', handle: '@ifeoma');
        });
      }

      if (mounted) {
        context.pop();
        if (widget.session.tagHandle == null) {
          context.push(R.s06);
        }
      }
    } catch (e) {
      setState(() {
        _error = 'Sign-in could not be completed. Try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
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
          const SizedBox(height: 18),

          // Illustration
          Center(
            child: SvgPicture.asset(
              _artFile,
              width: 100,
              height: 100,
              placeholderBuilder: (_) => Icon(
                PhosphorIconsRegular.userCircle,
                size: 80,
                color: px.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title & Body
          Text(
            _title,
            textAlign: TextAlign.center,
            style: PlixType.titleLarge.copyWith(
              color: px.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _body,
            textAlign: TextAlign.center,
            style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
          ),
          const SizedBox(height: 24),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: PlixType.bodySmall.copyWith(color: px.error),
              ),
            ),

          // Google Button
          OutlinedButton(
            onPressed: _loading ? null : _signInWithGoogle,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(color: px.lineStrong),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(PlixRadius.full),
              ),
            ),
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIconsRegular.googleLogo, color: px.ink, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'Continue with Google',
                        style: PlixType.titleMedium.copyWith(
                          color: px.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          // Dismiss "Not now"
          TextButton(
            onPressed: () => context.pop(),
            child: Text(
              'Not now',
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}
