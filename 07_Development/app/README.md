# Plix app (Flutter skeleton)

**Not compiled.** Written by hand on 2026-11-06. There's no Flutter SDK on this machine. There's no feature UI either: Phase 06 screens aren't approved yet, so every screen is a `PlaceholderPage` that shows its screen ID.

## What's here
- `pubspec.yaml`: `plix_design_system` by path, `phosphor_flutter`, `go_router`. Other packages are added feature by feature (`../Technical_Setup.md` §7).
- `lib/router/`: the architecture's navigation (ARCH §2, PRD §7 v0.6):
  - 4 tab stacks (Library · Explore · Leaderboard · Me) in a `StatefulShellRoute`
  - the floating Scan button (`PlixScanButton`), shown on S10, S11, S12 ("Add pages"), S14, S15, S16 and S30, and hidden everywhere else
  - nav-hidden routes on the root navigator: S01–S06, S13, S20, S33, S63 and T4
  - sheets as routes (S05, S21, S34, S40 full height, S42), so they're deep-linkable and Back closes them first
  - the landing rule (link first, then the questions, then Explore until there's a document, then Library)
  - `/r/<slug>` → S32, and `/scan?target=` for the shortcuts
  - an admin-route guard (UI only; the server is the real control)
  - the Me tab shows the person's Tag once signed in
- `lib/core/`: `Env` (dart-define config), `AppSession` (the router's facts), and the `PdfEngine` and `ScannerService` interfaces (TF R13 and §2).

## Nav is a placeholder
The locked nav (E1 clean white capsule + G1 lens + M1 slide, Phosphor Regular/Fill) is being ported into the DS Flutter package (DS v0.2.2). `shell.dart` uses a Material `NavigationBar` until that widget exists. The destinations, icons and rules stay the same.

## Splash: version C "Resolve"
Picked by Mikky on 2026-11-08 (feedback n001). Design: `06_Mobile_App/UI_Screens/S01-splash/` (`?v=start|mid|end|play`); the versions page is `06_Mobile_App/Prototypes/versions/n001-splash/`. The system splash shows the symbol. Flutter then plays one move from that same frame: the icon glides left and the wordmark slides out from behind it. The app is usable at about 1.0 s.

**1. Android 12+ system splash (`androidx.core:core-splashscreen`, so API 24–30 get the same look)**
- `windowSplashScreenAnimatedIcon` is a static vector of the S1 symbol (`shared/brand/logo/symbol/plix-symbol.svg`, converted to a VectorDrawable with the paths untouched). It's centred in the 288 dp icon-without-background canvas at **112 dp wide**, which stays inside the 192 dp mask circle. There's no icon background, no branding image and no AVD.
- `windowSplashScreenBackground`: light `@color/plix_background` (#FFFFFF). Dark (`values-night`): **neutral.950** (#110C11), the approved ground for the symbol and the L2 lockup. Set the status and navigation bars to the same ground, light icons in dark.
- `postSplashScreenTheme` is the normal app theme. Don't add `setKeepOnScreenCondition` or an exit animation: the system splash should leave on Flutter's first frame, and that frame is the same picture (check this on the first device build).

**2. Flutter's S01 route (`R.s01`, `/splash`): one controller, about 1.05 s**
Its first frame has to match the system splash exactly. Use the same ground, and put the symbol 112 dp wide at the centre of the **full window** (`MediaQuery.sizeOf`, not a `SafeArea`), because the system splash centres on the window. Then the horizontal lockup takes over: L1 `plix-lockup-horizontal.svg` in light, L2 `-on-dark.svg` in dark, untouched, 220 dp wide at rest, centred. Paint order is wordmark → sticker → flap, so the wordmark comes out from *behind* the sticker. Times are from the first frame:

| Beat | Start → end | What moves | Curve |
|---|---|---|---|
| Hold | 0 → 100 ms (`PlixDurations.instant`) | nothing: the system-splash frame | n/a |
| Move | 100 → 600 ms (`PlixDurations.longer`) | sticker + flap: from scale ×(112 / the sticker's width in the lockup), centred on the screen, to scale 1 at their place in the lockup. Transform origin is the centre of the sticker's bounds | `PlixEasing.emphasizedDecelerate` (0.05, 0.7, 0.1, 1) |
| Move (same beat) | 100 → 600 ms | wordmark: translateX from −16 % of the lockup's width to 0 | `PlixEasing.emphasizedDecelerate` |
| Wordmark in | 160 → 360 ms (`PlixDurations.short`) | wordmark opacity 0 → 1 | `PlixEasing.standard` (0.2, 0, 0, 1) |
| Lockup out | 700 → 850 ms (`PlixDurations.fast`) | the whole lockup: opacity 1 → 0, scale 1 → 0.96 about its centre. The splash is now bare ground | `PlixEasing.standard` |
| Hand-off | 850 → 1050 ms | the next route (S02 on first launch, otherwise the landing rules) fades in over the bare ground. **Never start it before the lockup has gone**: logo and content must not show together (PM, 2026-11-08) | `PlixEasing.standard`, 200 ms |

- Build it as an `AnimationController` (980 ms) with `Interval`s (0 → 850 ms), animating only `Transform` and `Opacity` (no layout). Start the hand-off with `context.go(target)` and a `CustomTransitionPage` fade, so S01 isn't kept in the back stack.
- **Tap to skip:** a tap anywhere freezes the move where it is, plays the 150 ms lockup-out from there, then the hand-off.
- **Remove animations** (`MediaQuery.disableAnimationsOf`): no movement. The symbol frame cross-fades to the resolved lockup in 150 ms linear (`PlixMotion.reduced`), it holds, at 400 ms it fades out (150 ms linear, no scale), then the next route fades in, again 150 ms linear.
- No haptic, no sound, nothing else on screen. Don't wait for data: the landing rule is decided while the move plays.
- The prototype runs the same timeline on the web (`S01-splash/index.html`, `Prototypes/wire.js` `REVEAL.S01`). Its hand-off uses the prototype's shared page fade (300 ms) instead of 200 ms, so S02 is fully in at about 1.15 s there.
- **To check on the first device build:** that the VectorDrawable's 112 dp matches Flutter's first frame pixel for pixel on a 360 dp and a 412 dp phone, in light and dark. Screen-record it and step through the frames.

## First run (after the tools are approved)
```bash
cd 07_Development/app
flutter create --project-name plix --org app.useplix --platforms android .   # generates android/, keeps lib/
# set applicationId "app.useplix" in android/app/build.gradle(.kts) (PRD §6), minSdk 24, targetSdk 35
cp env/dev.example.json env/dev.json
flutter pub get && flutter analyze
flutter run --dart-define-from-file=env/dev.json
```
Things to check on that first analyze, all written from memory and not verified against pub.dev today:
- `GoRouterState.topRoute` (go_router 13+)
- the `PhosphorIconsRegular` / `PhosphorIconsFill` names (`bookOpen`, `compass`, `ranking`, `userCircle`)
- `ModalBottomSheetRoute`'s parameters
- the package versions in `pubspec.yaml`

The DS package itself has never been analyzed either (DS README), so run `flutter analyze` there first.
