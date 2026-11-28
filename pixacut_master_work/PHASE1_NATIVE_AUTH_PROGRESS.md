# PixaCut Phase 1 — Native Google Authentication

## Phase 0 approval
Approved by user on 2026-11-28. Phase 0 baseline/UI spec remains the agreed reference.

## Initial Phase 1 source audit
- Account screen currently uses Firebase `signInWithPopup` on Flutter web and `google_sign_in` plugin on non-web Flutter targets.
- The installed Capacitor shell runs Flutter Web inside Android WebView. `kIsWeb` is therefore true in the wrapped APK, so the account screen currently attempts popup-based sign-in instead of a native Capacitor Google-auth flow.
- `web/pixcut-capacitor-bridge.js` exposes camera, share, and haptic methods only; it has no authentication bridge.
- API service obtains Firebase ID tokens via `User.getIdToken()` but does not have a common 401 retry wrapper that force-refreshes the token.
- Firebase initialization is best-effort and silently catches missing configuration.
- Capacitor config and package currently contain no Google authentication plugin.

## Blockers / required user or project-owner configuration
- Firebase project/app configuration for web and Android.
- Google OAuth Android client configuration, package name and signing SHA fingerprints (debug and release).
- Choose and configure the supported Capacitor Google auth plugin, its client ID and Android redirect/intent requirements.
- Firebase Auth Google provider enabled in Firebase Console.
- Android SDK/Gradle/ADB and a physical Android test device are unavailable in this build environment.

## Source changes in this checkpoint
- Added the Capacitor Google Auth dependency declaration (`@codetrix-studio/capacitor-google-auth` ^3.4.0) to the shell package manifest. Dependency installation/sync remains unverified.
- Added a JS bridge contract for native Google sign-in/sign-out, returning normalized cancellation, missing-plugin, missing OAuth client ID and failure states; it initializes the plugin with `window.PIXACUT_GOOGLE_WEB_CLIENT_ID` when configured. ID token is returned only to the Dart auth layer. The client ID must be configured before release.
- Added Dart interop/stub methods for the native bridge.
- Updated the Account page: Capacitor WebView now routes through native bridge and exchanges Google ID token with Firebase; ordinary web keeps Firebase popup; sign-out invokes native plugin when present.
- No OAuth client IDs, Firebase config, SHA fingerprints, plugin installation, Android sync, APK build or device testing were available. Native auth is NOT verified/production-ready.

## Next implementation sequence after configuration
1. Add and configure a Capacitor-compatible Google Auth plugin (version compatible with Capacitor 6).
2. Add a JS bridge that returns Google ID token (and optional access token) and supports sign-out, cancellation, and normalized error results.
3. Add Dart interop methods and exchange the Google ID token for Firebase `GoogleAuthProvider` credential.
4. Retain Firebase popup fallback only for non-Capacitor web.
5. Add authenticated API request helper that retries once after forced Firebase ID-token refresh on 401; ensure multipart uploads can rebuild their request for retry.
6. Verify sign-in, sign-out, cancellation, token refresh, API 401 retry and account deletion on web and Android device.

## Validation
- Baseline backend test suite: 27/27 passed (Phase 0).
- Flutter analyze/test/build cannot run: Flutter SDK is not installed.
- Android build/device checks cannot run: Android SDK, Gradle and ADB are not installed.
- This report is a source audit/checkpoint, not a claim of a working native authentication implementation.
