import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../router/routes.dart';

/// S05 · Sign In Bottom Sheet
/// Native Google & Apple SDK authentication + Supabase Email/Password.
/// Implements solid reconciliation against `public.profiles` to prevent duplicate user tags or multiple IDs.
class S05SignInSheet extends StatefulWidget {
  const S05SignInSheet({super.key, required this.session, this.reason = SignInReason.backup});

  final AppSession session;
  final SignInReason reason;

  @override
  State<S05SignInSheet> createState() => _S05SignInSheetState();
}

class _S05SignInSheetState extends State<S05SignInSheet> {
  bool _loading = false;
  String? _loadingProvider; // 'apple', 'google', 'email'
  String? _error;
  bool _showEmailForm = false;
  bool _isSignUp = false;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _title {
    if (_showEmailForm && _isSignUp) {
      return 'Create an account';
    }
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
    if (_showEmailForm && _isSignUp) {
      return 'Create your student account to back up and share notes.';
    }
    switch (widget.reason) {
      case SignInReason.publish:
        return 'Your notes go live under your Tag.';
      case SignInReason.backup:
        return 'Your documents stay private.';
      case SignInReason.report:
        return 'It helps keep Plix fair.';
      case SignInReason.send:
        return 'People see your Tag, not your name.';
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

  /// Reconciles the authenticated user with their canonical profile row or auth metadata.
  /// If the user already has a Tag/profile, restores it directly without creating a duplicate.
  Future<void> _handleSuccess(User user) async {
    if (!mounted) return;

    // 1. Try public.profiles first
    try {
      final profile = await SupabaseConfig.client
          .from('profiles')
          .select('handle, emoji, avatar_colour')
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null &&
          profile['handle'] != null &&
          (profile['handle'] as String).trim().isNotEmpty) {
        final raw = profile['handle'] as String;
        final handle = raw.startsWith('@') ? raw : '@$raw';
        widget.session.setTag(
          handle: handle,
          emoji: profile['emoji'] ?? '🐝',
          colour: profile['avatar_colour'] ?? 'coral',
        );
        if (mounted) {
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Welcome back, $handle!')),
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('Profile reconciliation check notice: $e');
    }

    // 2. Fallback to Supabase Auth user_metadata (immune to table permission errors)
    try {
      final meta = user.userMetadata;
      if (meta != null &&
          meta['handle'] != null &&
          (meta['handle'] as String).trim().isNotEmpty) {
        final raw = meta['handle'] as String;
        final handle = raw.startsWith('@') ? raw : '@$raw';
        widget.session.setTag(
          handle: handle,
          emoji: meta['emoji'] ?? '🐝',
          colour: meta['avatar_colour'] ?? 'coral',
        );
        if (mounted) {
          context.pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Welcome back, $handle!')),
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('User metadata reconciliation notice: $e');
    }

    if (mounted) {
      context.pop();
      // First-time user without a Tag: navigate to S06 Tag creation
      context.push(R.s06);
    }
  }

  /// Extracts the nonce claim from an OpenID Connect JWT ID token if present.
  String? _extractJwtNonce(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length >= 2) {
        String payload = parts[1];
        switch (payload.length % 4) {
          case 2:
            payload += '==';
            break;
          case 3:
            payload += '=';
            break;
        }
        final decoded = utf8.decode(base64Url.decode(payload));
        final map = jsonDecode(decoded);
        if (map is Map<String, dynamic> && map.containsKey('nonce')) {
          final n = map['nonce'];
          if (n is String && n.isNotEmpty) return n;
        }
      }
    } catch (e) {
      debugPrint('Error extracting JWT nonce: $e');
    }
    return null;
  }

  /// Native Apple Sign-In using Sign in with Apple SDK + Supabase signInWithIdToken
  Future<void> _signInWithApple() async {
    setState(() {
      _loading = true;
      _loadingProvider = 'apple';
      _error = null;
    });

    try {
      final rawNonce = SupabaseConfig.client.auth.generateRawNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );

      final idToken = credential.identityToken;
      if (idToken == null) {
        throw const AuthException('No Apple ID Token returned.');
      }

      final hasNonceInToken = _extractJwtNonce(idToken) != null;

      AuthResponse response;
      try {
        response = await SupabaseConfig.client.auth.signInWithIdToken(
          provider: OAuthProvider.apple,
          idToken: idToken,
          nonce: hasNonceInToken ? rawNonce : null,
        );
      } catch (e) {
        if (e.toString().toLowerCase().contains('nonce')) {
          // Retry with alternate nonce configuration if Supabase server expects the other
          response = await SupabaseConfig.client.auth.signInWithIdToken(
            provider: OAuthProvider.apple,
            idToken: idToken,
            nonce: hasNonceInToken ? null : rawNonce,
          );
        } else {
          rethrow;
        }
      }

      if (response.user != null) {
        await _handleSuccess(response.user!);
      }
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        if (mounted) {
          setState(() {
            _loading = false;
            _loadingProvider = null;
          });
        }
        return;
      }
      debugPrint('Apple sign-in authorization error: ${e.code} - ${e.message}');
      if (mounted) {
        setState(() {
          _error = e.message.isNotEmpty ? e.message : 'Apple authorization failed (${e.code.name}).';
          _loading = false;
          _loadingProvider = null;
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingProvider = null;
        });
      }
    } catch (e) {
      debugPrint('Apple sign-in error: $e');
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
          _loadingProvider = null;
        });
      }
    }
  }

  /// Native Google Sign-In using GoogleSignIn SDK + Supabase signInWithIdToken
  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _loadingProvider = 'google';
      _error = null;
    });

    try {
      // With GIDClientID and GIDServerClientID configured in Info.plist (iOS)
      // and Android SHA-1 + package name configured in Google Cloud Console,
      // no platform checks are needed in Dart initialization:
      // iOS automatically picks up its client ID from Info.plist, and serverClientId
      // provides the audience for Supabase to verify the Google ID token.
      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId: SupabaseConfig.googleWebClientId,
        scopes: ['email', 'profile'],
      );

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        // User cancelled native picker
        if (mounted) {
          setState(() {
            _loading = false;
            _loadingProvider = null;
          });
        }
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const AuthException('No Google ID Token found from authentication.');
      }

      final extractedNonce = _extractJwtNonce(idToken);

      AuthResponse response;
      try {
        response = await SupabaseConfig.client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
          nonce: extractedNonce,
        );
      } catch (e) {
        if (e.toString().toLowerCase().contains('nonce')) {
          // Retry with alternate nonce configuration if Supabase server expects the other
          response = await SupabaseConfig.client.auth.signInWithIdToken(
            provider: OAuthProvider.google,
            idToken: idToken,
            accessToken: accessToken,
            nonce: extractedNonce == null ? '' : null,
          );
        } else {
          rethrow;
        }
      }

      if (response.user != null) {
        await _handleSuccess(response.user!);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingProvider = null;
        });
      }
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      if (mounted) {
        setState(() {
          _error = "Google sign-in could not be completed. Try again.";
          _loading = false;
          _loadingProvider = null;
        });
      }
    }
  }

  /// Submits Email and Password for either Sign In or Sign Up
  Future<void> _submitEmail() async {
    final email = _emailController.text.trim();
    final pass = _passwordController.text;

    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please enter both email and password.');
      return;
    }

    if (pass.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _loading = true;
      _loadingProvider = 'email';
      _error = null;
    });

    try {
      if (_isSignUp) {
        final AuthResponse res = await SupabaseConfig.client.auth.signUp(
          email: email,
          password: pass,
        );
        if (res.session == null && res.user != null) {
          if (mounted) {
            setState(() {
              _loading = false;
              _loadingProvider = null;
              _error = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account created! Please check your email to confirm.'),
                duration: Duration(seconds: 4),
              ),
            );
          }
          return;
        } else if (res.user != null) {
          await _handleSuccess(res.user!);
        }
      } else {
        final AuthResponse res = await SupabaseConfig.client.auth.signInWithPassword(
          email: email,
          password: pass,
        );
        if (res.user != null) {
          await _handleSuccess(res.user!);
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingProvider = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = "Authentication failed. Try again.";
          _loading = false;
          _loadingProvider = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    final isAppleLoading = _loading && _loadingProvider == 'apple';
    final isGoogleLoading = _loading && _loadingProvider == 'google';

    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
      ),
      padding: EdgeInsets.fromLTRB(24, 8, 24, MediaQuery.of(context).viewInsets.bottom + 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 4, bottom: 16),
                decoration: BoxDecoration(
                  color: px.lineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Illustration
            Center(
              child: SvgPicture.asset(
                _artFile,
                width: 80,
                height: 80,
                placeholderBuilder: (_) => Icon(
                  PhosphorIconsRegular.userCircle,
                  size: 72,
                  color: px.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Title & Body
            Text(
              _title,
              textAlign: TextAlign.center,
              style: PlixType.titleLarge.copyWith(
                color: px.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _body,
              textAlign: TextAlign.center,
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
            const SizedBox(height: 20),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(PhosphorIconsRegular.warningCircle, color: px.error, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: PlixType.bodySmall.copyWith(color: px.error),
                      ),
                    ),
                  ],
                ),
              ),

            if (!_showEmailForm) ...[
              // Continue with Apple (Native SDK)
              ElevatedButton.icon(
                onPressed: _loading ? null : _signInWithApple,
                icon: isAppleLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: px.ink),
                      )
                    : Icon(PhosphorIconsFill.appleLogo, color: px.ink, size: 20),
                label: Text(
                  isAppleLoading ? 'Connecting to Apple...' : 'Continue with Apple',
                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.surfaceContainerLow,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
              const SizedBox(height: 10),

              // Continue with Google (Native SDK)
              ElevatedButton.icon(
                onPressed: _loading ? null : _signInWithGoogle,
                icon: isGoogleLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: px.ink),
                      )
                    : Icon(PhosphorIconsRegular.googleLogo, color: px.ink, size: 20),
                label: Text(
                  isGoogleLoading ? 'Connecting to Google...' : 'Continue with Google',
                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.surfaceContainerLow,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
              const SizedBox(height: 10),

              // Continue with email
              ElevatedButton.icon(
                onPressed: _loading ? null : () => setState(() => _showEmailForm = true),
                icon: Icon(PhosphorIconsRegular.envelopeSimple, color: px.ink, size: 20),
                label: Text(
                  'Continue with email',
                  style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.surfaceContainerLow,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),

              if (_loading)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: px.inkMuted),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Authenticating with Plix...',
                        style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                      ),
                    ],
                  ),
                ),
            ] else ...[
              // Email field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'you@example.com',
                  filled: true,
                  fillColor: px.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Password field
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'At least 6 characters',
                  filled: true,
                  fillColor: px.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash,
                      color: px.inkMuted,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Submit email button
              ElevatedButton(
                onPressed: _loading ? null : _submitEmail,
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(_isSignUp ? 'Create account' : 'Sign in', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              const SizedBox(height: 8),

              // Toggle between Sign In and Sign Up
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isSignUp ? 'Already have an account?' : "Don't have an account?",
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _isSignUp = !_isSignUp;
                      _error = null;
                    }),
                    child: Text(
                      _isSignUp ? 'Sign in' : 'Create account',
                      style: PlixType.bodySmall.copyWith(
                        color: px.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              TextButton(
                onPressed: () => setState(() {
                  _showEmailForm = false;
                  _error = null;
                }),
                child: Text('All sign-in options', style: TextStyle(color: px.inkMuted)),
              ),
            ],

            const SizedBox(height: 8),

            // Dismiss "Not now"
            TextButton(
              onPressed: () => context.pop(),
              child: Text(
                'Not now',
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
            ),
            const SizedBox(height: 4),

            // Quiet promise
            Text(
              'You never need an account to explore or download.',
              textAlign: TextAlign.center,
              style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
