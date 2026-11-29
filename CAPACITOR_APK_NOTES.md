# Capacitor installed-app changes (2026-11-28)

## Changed
- backend/src/cors.js (new) + server.js: CORS now allows DELETE/OPTIONS and is configured from CORS_ORIGINS; .env.example lists https://localhost and capacitor://localhost. Test: backend/test/cors.test.js (6/6 pass).
- web/index.html: service worker is not registered inside the installed app, and any existing one is unregistered.
- capacitor/capacitor.config.json: cleartext off, mixed content off, removed obsolete bundledWebRuntime.
- capacitor/package.json + scripts/check-config.mjs + scripts/build-android.sh: build fails if PIX_API_BASE_URL is missing, non-https or local; CanvasKit is bundled; manifest is patched; debug APK and release AAB commands.
- capacitor/README.md rewritten.

## Verified
- node --test test/cors.test.js: 6/6. node --check server.js. bash -n build script. check-config.mjs accepts https://api.example.com and rejects empty, http and local addresses.

## Not verified / not done
- Flutter web build, cap sync, Gradle build, device run: none were run (no SDKs here).
- Native Google sign-in is NOT wired (see capacitor/README.md). Until then the APK cannot sign in.
- The --no-web-resources-cdn flag and Capacitor plugin versions need checking against your installed versions.
- Open bugs from the audit remain: premium-sticker trial CHECK constraint (needs migration 002), fake animations/effects, global (non-per-clip) operations, device-ID spoofing, in-memory export download.

## Addendum for the master prompt (replace Phase 2 item 3 and Phase 6 items 2 and 4)
- Runtime is a Capacitor WebView around the Flutter web build; the server stays for auth, trials, uploads and export. Do not introduce dart:io-only code paths.
- Keep the server renderer, but: stream exports to disk through a small native Capacitor plugin instead of base64 in JS; add per-user storage and render quotas; make export cost-bounded.
- Wire native Google sign-in with @capacitor-firebase/authentication and exchange the credential for a Firebase session usable by the web SDK; test sign-in, token refresh and sign-out on a device.
- Add a Kotlin Capacitor plugin for Play Integrity (attested device key sent to /api/trials/consume and /api/render/start) and Android Block Store; treat sideloaded builds as lower trust.
- Add migration 002 for the 'stickers' trial feature and tests; fix CORS tests and keep them passing.

## Update: stickers and Firebase file
- backend/migrations/002_stickers_trial.sql allows 'stickers' in all three trial tables; db.js now runs every numbered migration once (pixcut_schema_migrations). trialStatus reports stickers. Tests: backend/test/sticker_trial.test.js (source-level; no Postgres was available here, so the SQL has not been run against a real database).
- build-android.sh copies ../google-services.json into capacitor/android/app/.
