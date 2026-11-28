# PixaCut 0.3 — wired rendering + cross-platform foundation

PixaCut is a local-first Flutter editor prototype with a cloud FFmpeg renderer. It targets Flutter native Android/iOS and Flutter web/PWA; an optional Capacitor shell wraps the web build. **This archive is not yet a production release or build-certified.** Flutter/Dart are unavailable in the build environment, so no Dart analyzer, Flutter test, web build, APK, or iOS build was run.

## Implemented in this revision

### App and media
- First-visit welcome/START EDITING gate, project history, create/reopen/rename/duplicate/delete.
- Media and audio import, image/video preview, camera capture, voiceover capture; web voiceover blob conversion into persistent Hive/IndexedDB bytes.
- Media uploads use streaming multipart on native path-based files; web stored bytes use browser multipart upload.
- Timeline clip selection, trim dialog, split marker, reorder, undo/redo, crop aspect presets, speed, volume, adjustments, rotate, flip, canvas background color.
- Text overlays: text, font selection, style, color, stroke, shadow, opacity, position and transform; render text uses DejaVu font fallback (selected UI fonts are not all bundled into the render container).
- Audio: device audio import, voiceover, extraction from source video, volume, fade-in/out, EQ bass/treble and denoise controls. The render server mixes audio and keeps source-video audio unless that clip is extracted/muted.
- Original sample images and short sample video assets remain bundled.

### Creative catalog
- 50 filters, 50 effects, 50 animations. Each category has 25 permanently free and 25 Pro entries.
- Every catalog entry has a backend FFmpeg recipe or an explicitly approximate effect/animation recipe.
- The backend tests execute every one of the 150 recipe strings against FFmpeg and catch invalid filters/expressions. These are still not all mathematically faithful effects; approximations are noted in the catalog copy.
- Filters and effects stack in render operation order. Animation recipe selections are applied to the video render.

### Render/export
- Real PNG export for image projects; MP4 render for video projects.
- H.264, HEVC (fallback to H.264 if the encoder is unavailable), crop/aspect ratio, export resolution and FPS, trim ranges, split markers, playback speed, adjustments, filter/effect/animation recipes, rotate/flip, canvas color, text overlay.
- Source-video audio is extracted and aligned across clip segments (silent segments fill image/no-audio gaps); imported/voiceover/extracted audio is mixed. Fade, EQ and denoise are rendered.
- Server-owned upload assets, Firebase-authenticated render job start/status/download, a bounded render queue, per-user job cap, 250 MB upload cap, and cleanup of uploads and render output after 24 hours.
- Native Android export downloads to a temporary file and opens the share/save sheet. Web downloads/share uses browser-supported sharing where available.

### Trials and entitlements
- 20 trial applications per Pro category (filters, effects, animations) and 20 audio import/voiceover/extraction uses.
- Secure-storage installation identifier, server-side device/account counters, signed trial grants bound to user, project, operation and installation hash; server verifies catalog tier and grants before render.
- Pro entitlements are server-checked. Client counters alone do not authorize export.
- Trial identity is tied to an installation ID, not a hardware-attested device ID. Reinstalling, clearing secure storage, rooted devices or device-ID spoofing may bypass the limit until platform attestation/App Check is implemented.

#
## November 27 source audit update

The current backend working update includes: idempotent server trial-operation consumption (same operation retries return the original grant without consuming another count); required signing-secret checks before trial counters are charged; signature timing-safe verification and tighter grant age/use-number validation; MIME signature validation on uploads using a bounded 64-byte read; server validation of edit-operation count and export settings; numeric clamping in render recipes; fontconfig-based font resolution with style support; portrait/landscape resolution sizing based on the short side; render cancellation (API + app dialog); per-user and global queue bounds; upload/render temporary-file cleanup.

Current backend verification: `node --test` runs 11 tests including real image/video exports, 150 catalog recipe execution, media signature tests, font-resolution tests, trial idempotency source checks, FFmpeg cancellation, and landscape/square/portrait output-size assertions. This does **not** include Postgres/Firebase integration tests or any Flutter/browser/native build.

## Backend
- Express API, Firebase Admin token verification, Postgres persistence, asset ownership, render-job ownership, rate limiting, CORS allowlist, Helmet, render queue, cleanup worker, and account-data deletion endpoint.
- BYOK prompt testing/request execution for OpenAI-compatible APIs and Anthropic endpoints. The key is sent through the authenticated backend request but is not persisted server-side. Allowed provider hostnames must be explicitly configured.
- Firebase Google sign-in UI is included. Firebase project options, Google OAuth clients, service-account credentials, Android/iOS host projects and OAuth SHA/package details are not bundled.

## Backend setup (Docker)

1. Copy `backend/.env.example` to `backend/.env`.
2. Replace all sample secrets with strong random secrets. Configure Firebase Admin service-account JSON (as a one-line JSON string), `PIX_DEVICE_HASH_SECRET`, `PIX_TRIAL_SIGNING_SECRET`, allowed origins, and BYOK provider hostname allowlist.
3. For the local Docker Compose DB, set `POSTGRES_PASSWORD` in the env file. Compose supplies `DATABASE_URL` to the API service using the DB service name.
4. Start the backend:

```sh
cd backend
cp .env.example .env
# edit .env with real secrets, CORS origins, and Firebase service account
 docker compose up --build -d
```

5. Configure the PixaCut API URL in app Settings (HTTPS in production), or build with:

```sh
flutter build web --release --dart-define=PIX_API_BASE_URL=https://api.yourdomain.com
flutter build apk --release --dart-define=PIX_API_BASE_URL=https://api.yourdomain.com
```

Render API routes:
- `GET /health`
- `GET /api/me/entitlement?deviceId=...`
- `POST /api/trials/consume`
- `POST /api/media` (multipart upload)
- `POST /api/render/start`
- `GET /api/render/:id`
- `GET /api/render/:id/download`
- `POST /api/ai/request`
- `POST /api/account/delete`

All `/api` routes except the signed payment webhook require a valid Firebase ID token. Media and render-job ownership is checked. Upload assets are removed after render; finished exports expire after 24 hours.

## BYOK providers

Supported through the backend request adapter:
- OpenAI-compatible `.../chat/completions` endpoints (OpenAI, OpenRouter, or other compatible hosts if allowlisted).
- Anthropic `.../v1/messages` endpoints.

Set `BYOK_PROXY_ALLOWED_HOSTS` to a comma-separated hostname allowlist. Only HTTPS is accepted, provider requests have a 45-second timeout and 15 requests/minute limit per IP. Avoid entering private/internal hostnames. Configure the provider endpoint and model exactly as required by that provider. The BYOK screen has a test request.


Font handling now resolves the selected family/style through fontconfig in the render container. The 50-entry UI font catalog is still a selection catalog—not a guarantee of 50 bundled/licensed distinct font files. Preview/export font parity and bundled-font license inventory remain release tasks.

## Billing — intentionally not activated

Flutterwave billing is **disabled** in this source. Speculative checkout/webhook routes and configurable V4 endpoint/payload variables were removed because the current official V4 contract could not be fact-checked in this offline environment. Only the requested server-side credential placeholders remain (`FLW_CLIENT_ID`, `FLW_CLIENT_SECRET`, `FLW_ENCRYPTION_KEY`, `FLW_SECRET_HASH`); they are not used yet. The subscription screen has no active payment button, avoiding a charge without verified entitlement activation. Complete and test the current official Flutterwave V4 flow before enabling billing.

## Native host generation

The Android manifest and iOS permission-string fragment are included, but Flutter-generated Gradle/Xcode host projects are not. With Flutter installed, run:

```sh
./scripts/bootstrap-native-hosts.sh
```

Then configure Firebase (`google-services.json`, Firebase plugin, SHA fingerprints, iOS `GoogleService-Info.plist` and plist merge), review permissions, and run:

```sh
flutter pub get
flutter analyze
flutter test
flutter build web --release
flutter build apk --release
```

Android file access uses system pickers/SAF where possible; broad storage permissions are intentionally not requested. Camera and microphone permissions are declared and requested when the feature is invoked.

## Capacitor web APK

The `capacitor/` wrapper is separate from the native Flutter APK. It packages the Flutter web build. WebView camera/microphone, picker, IndexedDB, share, resume and permissions need real Android device testing:

```sh
cd capacitor
npm install
npm run build:web
npm run cap:add:android
npm run cap:sync
npm run cap:open
```

## Verified tests in this environment

Node and FFmpeg are available; Flutter/Dart are not.

```sh
cd backend
npm test
```

Tests verify 50 distinct entries and render recipe coverage for each catalog, exercise a real video render with trim/filter/effect/animation/audio mixing, render a still PNG with text, and execute all 150 FFmpeg recipe strings against FFmpeg. These tests do not substitute for Flutter analysis, API integration tests with Firebase/Postgres, PWA/browser tests, native builds, device tests, production security review, or legal review.

## Not yet implemented / release blockers

- Flutterwave V4 billing, transaction verification, webhook-to-entitlement activation, subscription renewal/cancellation/reconciliation, and payment history.
- Production Firebase client configuration and verified Google sign-in across web/native.
- Native Android/iOS host project generation and signing.
- True transition engine, keyframes, masks, chroma key, PiP, LUT loading, HSL/curves, stabilization, scene detection, background removal, captions, and a full timeline graph. These tools are not falsely recorded as edits when tapped.
- Per-layer audio timeline editing, clip-level volume/fades, waveform, extraction/relink management, precise independent clip trim/split and multi-track transition timing.
- Complete render implementation of all catalog approximations at pro quality, font licensing/bundling, memory proxies/thumbnails, native hardware encoder, local offline video export, and robust cancellation/recovery.
- App Check/platform attestation, installation identity anti-reset protection, monitoring, backups, data deletion policy review, accessibility, store legal text and release QA.

Do not release or take payment until the listed items are completed, Flutter builds are green, backend integration/device tests pass, secrets and Firebase config are set, and the legal/privacy/licensing review is complete.

## PixaCut branding, timeline, stickers, and Capacitor bridges (audit update)

- The visible product label is **PixaCut** across Flutter, PWA metadata, and Capacitor configuration.
- The supplied Firebase Web app configuration initializes Firebase on Web/PWA. It is a public client configuration, not a secret. Restrict the API key by allowed web origins and Firebase APIs. Native Android/iOS Firebase initialization still requires the platform app registrations and `google-services.json` / `GoogleService-Info.plist`; analytics is not initialized in this build.
- The timeline has vertical lane scrolling in this order: Main, Overlay, Audio, Stickers, Filters, Effects, Animations, then recoverable items and split markers. The Main lane has an add-media button. Main clips move by long-press drag; deleted main clips can be dragged to the front/end restore targets. Split markers can be dragged to a restore target to remove the cut/merge the adjacent segments.
- Fifty built-in stickers have animated Flutter preview motions. The first 25 are free; the last 25 use the 20-use Pro trial category. Export uses 50 verified Noto Sans Symbols 2 glyph overlays because FFmpeg's text renderer cannot render the system color emoji font. Export stickers are static glyphs; preview emoji and export symbols are not visually identical, and the sticker animation motion is not encoded in the output.
- Per-track audio trim, media opacity, and text opacity are now recorded separately and rendered. Audio trim is tested against FFmpeg. Media and audio track count/operation caps remain server safety limits (30 main assets, 40 combined media/audio assets, 5,000 edit operations), so this is not literally unlimited export capacity.
- The Capacitor JavaScript bridge provides native photo capture, temporary-file export/share, and light haptics. Native camera video capture in Capacitor is not bridged; video capture falls back to browser/WebView picker behavior. The Flutter native build's image-picker camera-video path is separate. WebView microphone capture and plugin permission behavior still require device testing.
- BYOK requests are wired for text prompts to configured OpenAI-compatible or Anthropic endpoints through the backend. The backend enforces HTTPS, exact host allowlisting, disallows credentials/IP/localhost and redirects, bounds prompts/responses, and parses provider response text. AI responses are displayed but are not converted into automatic editor operations; the app does not yet send video/image content to AI.

## Known editor/export limitations after this audit

- The text layer is still a single active text overlay; independent unlimited text layers, PiP, independent overlay timing, and full multi-layer compositing are not implemented.
- Filters/effects/animations are global edit operations, not independently timed per-clip tracks. The timeline lane list is vertically scrollable but does not yet provide full clip-level timing, waveform, snapping, keyframes, or segment drag editing.
- Split markers render as cuts during video export and can be removed/merged by dragging them to restore targets. Split pieces cannot yet be independently moved/edited on the timeline.
- Image export is still a PNG and cannot encode animation; animation operations preview/live and are rendered for video, not still PNG.
- Chroma key, masks, keyframes, PiP, speed curves, color curves, HSL, LUTs, stabilization, scene detection, background removal, auto captions, and independent audio split are explicitly unimplemented rather than fake edits.
- Flutter analysis/builds and Capacitor/Android/iOS device tests have not been run in this environment. Billing remains disabled; native Firebase platform config is not included.


## UX wiring update (2026-11-28)

- Editor tools are presented as icon buttons with small labels above icons; unsupported actions were removed from the More menu and dead Overlay/PiP controls are clearly non-actionable.
- Added a PixaCut AI chat/prompt helper launched by a sparkle icon in the editor app bar. BYOK text requests preserve recent chat context, enforce request-faithful prompts, offer copy/edit actions for both user and assistant messages, and an edit-note action that inserts assistant text as a project text layer. The assistant icon blinks during requests.
- Direct AI image/video generation, generated-media download/import actions, and provider-specific image/video jobs are not wired: the existing BYOK adapter is text-chat only. UI states this plainly.
- Openverse CC0 sound search now uses 20-item pages, page-count fallbacks, `preview_url` where available, CC0-only proxy results, and 30 MB download safety cap. Live API contract was not verified due to network/DNS unavailability.
- Removed unverified Flutterwave checkout/webhook implementations, speculative environment variables, broken Subscribe buttons and unused `url_launcher` dependency. Billing remains disabled.
- Flutter SDK is not installed in this environment; Dart compilation/analyzer and device/web interaction tests were not run. Backend tests and source catalog checks passed.
