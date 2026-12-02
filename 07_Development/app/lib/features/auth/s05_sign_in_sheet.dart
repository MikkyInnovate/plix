import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../annotate/annotate.dart';
import '../../core/config/supabase_config.dart';
import '../../core/session.dart';
import '../../ui/plix_form_field.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_sheet_frame.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';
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

  /// Set when sign-in succeeded and the sheet is still up: it shows the "You're signed in" state (Mikky, 2026-12-01).
  String? _signedInAs;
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
  /// Closes the sign-in sheet even when the router rebuilt it after the session changed (this State is then gone and
  /// a fresh copy of the sheet stays open: Mikky, 2026-12-01 "still no sign-in successful").
  void _closeSheet(GoRouter? router) {
    // Close THIS sheet's own route. Signing in changes the session, and the router can move its location (e.g. to /me)
    // while the sheet is still on screen; checking the location then left the sheet stuck on "Connecting to Google"
    // (Mikky, 2026-12-01). So: pop our route if it's on top, else remove it wherever it sits.
    final mine = _myRoute;
    if (mine != null && mine.isActive) {
      final nav = mine.navigator;
      if (mine.isCurrent) {
        nav?.pop();
      } else {
        nav?.removeRoute(mine);
      }
      return;
    }
    final r = router ?? (mounted ? GoRouter.of(context) : null);
    if (r == null) return;
    if (r.routerDelegate.currentConfiguration.uri.path == R.s05 && r.canPop()) r.pop();
  }

  ModalRoute<dynamic>? _myRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _myRoute = ModalRoute.of(context);
  }

  /// The sheet becomes a small success screen when it's still showing; if it already closed, a snackbar says it.
  void _showSignedIn(String handle, void Function(String) tell) {
    HapticFeedback.mediumImpact();
    // Always say it on the screen underneath too: the sheet may already be closing (its route was removed when the
    // session changed), and then the success view never shows (Mikky, 2026-12-01: "after signing in, no message").
    tell('You’re signed in as $handle.');
    annotateLog('signin: told signed in as $handle (sheet ${mounted ? 'mounted' : 'gone'})');
    if (mounted) {
      setState(() {
        _signedInAs = handle;
        _loading = false;
        _loadingProvider = null;
        _error = null;
      });
    }
  }

  String _signedInLabel() {
    final h = widget.session.tagHandle ?? '';
    return h.isEmpty ? 'your account' : h;
  }

  /// "You're signed in": a clear moment, then the student's own tap closes the sheet.
  List<Widget> _signedInView(BuildContext context) {
    final px = PlixTheme.of(context);
    return [
      const SizedBox(height: PlixSpace.s5),
      Center(
        child: Container(
          width: PlixSpace.s14,
          height: PlixSpace.s14,
          decoration: BoxDecoration(color: px.successContainer, shape: BoxShape.circle),
          child: Icon(PhosphorIconsBold.check, size: PlixSpace.s8, color: px.success),
        ),
      ),
      const SizedBox(height: PlixSpace.s5),
      Semantics(
        liveRegion: true,
        child: Text('You’re signed in', textAlign: TextAlign.center, style: PlixType.headlineSmall.copyWith(color: px.ink)),
      ),
      const SizedBox(height: PlixSpace.s2),
      Text('as ${_signedInAs ?? _signedInLabel()}. Your documents are backed up.', textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
      const SizedBox(height: PlixSpace.s7),
      PlixSheetButton(label: 'Done', onTap: () => Navigator.of(context).maybePop()),
    ];
  }

  Future<void> _handleSuccess(User user, {ScaffoldMessengerState? messenger, GoRouter? router}) async {
    // The sheet may already have closed itself when the session changed. The Tag is still saved and the message still
    // shows; only the navigation needs the sheet (Mikky, 2026-12-01: signed in, then asked to sign in again).
    final say = messenger ?? (mounted ? ScaffoldMessenger.of(context) : null);
    void tell(String m) {
      if (say != null) showPlixSnackOn(say, m);
    }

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
        _closeSheet(router);
        _showSignedIn(handle, tell);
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
        _closeSheet(router);
        _showSignedIn(handle, tell);
        return;
      }
    } catch (e) {
      debugPrint('User metadata reconciliation notice: $e');
    }

    // First-time user without a Tag: on to S06 Tag creation
    _closeSheet(router);
    (router ?? (mounted ? GoRouter.of(context) : null))?.push(R.s06);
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
    if (kIsWeb) {
      // the web build (test bench) has no Apple Services ID set up: say so plainly instead of a raw error
      setState(() => _error = 'Apple sign-in works in the iPhone app. Here, use Google or email.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context); // before anything can close the sheet
    final router = GoRouter.of(context);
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
        await _handleSuccess(response.user!, messenger: messenger, router: router);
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
      annotateLog('signin apple failed: ${e.code.name} ${e.message}');
      if (mounted) {
        setState(() {
          // Never show iOS's raw error. 1000 (unknown) is a build without the Sign in with Apple capability.
          _error = 'Apple sign-in isn’t available on this build. Use Google or email.';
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

  /// Web (the test bench): the native Google sheet doesn't exist in a browser, so go through Google's page and come
  /// back to this same address; supabase_flutter picks the session up from the return URL on load.
  Future<void> _signInWithGoogleWeb() async {
    annotateLog('signin google web redirect');
    setState(() {
      _loading = true;
      _loadingProvider = 'google';
      _error = null;
    });
    try {
      final back = Uri.base.removeFragment().toString();
      await SupabaseConfig.client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: back);
    } catch (e) {
      annotateLog('signin google web error $e');
      if (mounted) setState(() => _error = "Google sign-in didn't start. Try email instead.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Native Google Sign-In using GoogleSignIn SDK + Supabase signInWithIdToken
  Future<void> _signInWithGoogle() async {
    if (kIsWeb) return _signInWithGoogleWeb();
    final messenger = ScaffoldMessenger.of(context); // before anything can close the sheet
    final router = GoRouter.of(context);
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

      annotateLog('signin google: tapped');
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      annotateLog('signin google: picker returned ${googleUser == null ? 'nothing (cancelled or closed)' : 'an account'}');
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

      annotateLog('signin google: id token ${idToken == null ? 'missing' : 'ok'}');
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

      annotateLog('signin google: server ${response.user != null ? 'signed in' : 'returned no user'}');
      if (response.user != null) {
        await _handleSuccess(response.user!, messenger: messenger, router: router);
        annotateLog('signin google: done, sheet ${mounted ? 'still open' : 'closed'}');
        if (mounted) setState(() { _loading = false; _loadingProvider = null; }); // never leave "Connecting…" up
      }
    } on AuthException catch (e) {
      annotateLog('signin google auth: ${e.statusCode} ${e.message}');
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
          _loadingProvider = null;
        });
      }
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      annotateLog('signin google failed: $e');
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
    final messenger = ScaffoldMessenger.of(context); // before anything can close the sheet
    final router = GoRouter.of(context);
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
            showPlixSnack(context, 'Account created! Please check your email to confirm.');
          }
          return;
        } else if (res.user != null) {
          await _handleSuccess(res.user!, messenger: messenger, router: router);
        }
      } else {
        final AuthResponse res = await SupabaseConfig.client.auth.signInWithPassword(
          email: email,
          password: pass,
        );
        if (res.user != null) {
          await _handleSuccess(res.user!, messenger: messenger, router: router);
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

  Widget _way({required String label, required Widget mark, required VoidCallback onTap, bool dark = false, bool busy = false, String busyLabel = ''}) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final fg = dark ? cs.onInverseSurface : px.ink;
    return PlixQuietButton(
      label: busy ? busyLabel : label,
      dark: dark,
      expand: true,
      color: dark ? null : px.surface,
      onTap: _loading && !busy ? null : (busy ? () {} : onTap),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: PlixC.buttonIconSize,
            child: busy
                ? CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth, color: fg)
                : IconTheme(data: IconThemeData(size: PlixC.buttonIconSize, color: _loading ? px.inkMuted : fg), child: mark),
          ),
          const SizedBox(width: PlixC.buttonGap),
          Flexible(child: Text(busy ? busyLabel : label)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final art = _artFile.split('/').last.replaceAll('-dark', '').replaceAll('.svg', '');
    final quiet = TextButton.styleFrom(foregroundColor: px.ink, overlayColor: Colors.transparent);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: px.surfaceContainerLow,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(PlixSpace.insetSheet, PlixSpace.s5, PlixSpace.insetSheet, MediaQuery.viewInsetsOf(context).bottom + PlixSpace.s5),
          child: AnimatedSize(
            duration: reduce ? Duration.zero : PlixMotion.tabSwitch.duration,
            curve: PlixMotion.tabSwitch.curve,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              // A sheet that opens (or is rebuilt by the router) after the session is already signed in shows the success state,
              // never the sign-in buttons again (Mikky, 2026-12-01: a fresh copy of the sheet asked to sign in again).
              children: (_signedInAs ?? (widget.session.signedIn ? _signedInLabel() : null)) != null
                  ? _signedInView(context)
                  : [
                Center(
                  child: Container(
                    width: PlixSpace.s9,
                    height: PlixSpace.s2,
                    margin: const EdgeInsets.only(bottom: PlixSpace.s6),
                    decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
                  ),
                ),
                if (!_showEmailForm) ...[
                  Align(alignment: AlignmentDirectional.centerStart, child: PlixArt(art, width: PlixSpace.s12, height: PlixSpace.s12)),
                  const SizedBox(height: PlixSpace.s5),
                  Semantics(header: true, child: Text(_title, style: PlixType.headlineSmall.copyWith(color: px.ink))),
                  const SizedBox(height: PlixSpace.s3),
                  Text(_body, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                ] else
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back to all sign-in options',
                        onPressed: () => setState(() {
                          _showEmailForm = false;
                          _error = null;
                        }),
                        icon: Icon(PlixIcons.back, color: px.ink),
                      ),
                      const SizedBox(width: PlixSpace.s3),
                      Expanded(
                        child: Text(
                          _isSignUp ? 'Create account' : 'Sign in with email',
                          style: PlixType.headlineSmall.copyWith(color: px.ink),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: PlixSpace.s7),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: PlixSpace.s5),
                    child: Semantics(
                      liveRegion: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(PlixIcons.alert, color: cs.error, size: PlixIcon.md),
                          const SizedBox(width: PlixSpace.s4),
                          Expanded(child: Text(_error!, style: PlixType.bodyMedium.copyWith(color: px.ink))),
                        ],
                      ),
                    ),
                  ),
                if (!_showEmailForm) ...[
                  _way(
                    label: 'Continue with Apple',
                    busyLabel: 'Connecting to Apple',
                    mark: const Icon(PhosphorIconsFill.appleLogo),
                    dark: true,
                    busy: _loading && _loadingProvider == 'apple',
                    onTap: _signInWithApple,
                  ),
                  const SizedBox(height: PlixSpace.s4),
                  _way(
                    label: 'Continue with Google',
                    busyLabel: 'Connecting to Google',
                    mark: SvgPicture.string(_googleG, width: PlixC.buttonIconSize, height: PlixC.buttonIconSize, semanticsLabel: 'Google'),
                    busy: _loading && _loadingProvider == 'google',
                    onTap: _signInWithGoogle,
                  ),
                  const SizedBox(height: PlixSpace.s4),
                  _way(
                    label: 'Continue with email',
                    mark: const Icon(PhosphorIconsRegular.envelopeSimple),
                    onTap: () => setState(() => _showEmailForm = true),
                  ),
                  const SizedBox(height: PlixSpace.s4),
                  TextButton(onPressed: _loading ? null : () => context.pop(), style: quiet, child: const Text('Not now')),
                  const SizedBox(height: PlixSpace.s4),
                  Text(
                    'You never need an account to explore or download.',
                    textAlign: TextAlign.center,
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                  ),
                ] else ...[
                  // The app's shared form field (lib/ui/plix_form_field.dart), as on S06 and S40.
                  PlixFormTextField(
                    label: 'Email',
                    controller: _emailController,
                    hint: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                  ),
                  const SizedBox(height: PlixSpace.s6), // field to field
                  PlixFormTextField(
                    label: 'Password',
                    controller: _passwordController,
                    hint: _isSignUp ? 'At least 6 characters' : 'Your password',
                    obscureText: _obscurePassword,
                    autofillHints: const [AutofillHints.password],
                    autocorrect: false,
                    suffix: TextButton(
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      style: TextButton.styleFrom(foregroundColor: px.inkMuted, overlayColor: Colors.transparent),
                      child: Text(_obscurePassword ? 'Show' : 'Hide'),
                    ),
                  ),
                  const SizedBox(height: PlixSpace.s7), // clear of the main button
                  // the form's main action: the glossy button, which stays itself while it works
                  PlixSheetButton(
                    label: _isSignUp ? 'Create account' : 'Sign in',
                    onTap: _loading ? () {} : _submitEmail,
                    child: _loading
                        ? const SizedBox.square(
                            dimension: PlixC.buttonIconSize,
                            child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth, color: PlixPalette.neutral0),
                          )
                        : null,
                  ),
                  const SizedBox(height: PlixSpace.s5),
                  TextButton(
                    onPressed: () => setState(() {
                      _isSignUp = !_isSignUp;
                      _error = null;
                    }),
                    style: quiet,
                    child: Text(_isSignUp ? 'I have an account' : 'Create account'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Google's standard four-colour "G" (Sign in with Google branding, light theme). The design's file uses masks and
/// filters that flutter_svg can't draw, so this is Google's plain-path mark.
const String _googleG = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
    '<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>' // lint-ok: Google brand colours
    '<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>'
    '<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>'
    '<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>'
    '</svg>';
