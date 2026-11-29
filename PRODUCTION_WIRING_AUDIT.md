# PIXCUT source wiring audit (2026-11-27)

## Changes in this update

- Trial consumption is idempotent by account + project + operation + feature. Retry requests return the same trial result/grant and don't spend another count.
- Trial grants require configured signing and device-hash secrets before the usage counter is charged; grant verification uses constant-time signature comparison, validates use number/project/operation/age, and checks the persisted grant.
- Uploaded media gets a signature sniff using only a bounded header read; mismatched MIME is rejected and the uploaded temporary file is removed. MP4/MOV/M4A, WebM, PNG, JPEG, WebP, GIF, WAV, OGG, FLAC and MP3/AAC signatures are recognized.
- Render input validates catalog tiers, operation count and export setting enums; numeric operations are clamped to safe ranges before becoming FFmpeg filter values.
- Export resolution now uses the short side for sizing: e.g. 480p landscape 854x480, 480p portrait 480x854, square 480x480.
- Server fontconfig resolves requested font family/style to a real installed font. Docker installs several font packages; the UI font catalog is not a promise of 50 bundled unique licensed faces and font-preview parity remains open.
- FFmpeg process cancellation is supported, the app export dialog has Cancel Export, and queued jobs can be cancelled. Queue depth and per-user active jobs are bounded. Render temp files are removed after completion/failure and output expires after 24 hours.
- Render cancellation and portrait/landscape sizing are covered by automated tests.

## Verification

- `scripts/source-check.sh`: passed (catalog counts, sample assets, configs/XML, Dart delimiters).
- Backend Node tests: 11/11 passed.
- All 150 filter/effect/animation recipes were executed through FFmpeg in tests.
- Real MP4 and PNG renders were tested; audio stream presence verified; 480p dimensions checked for landscape, portrait and square.
- Real FFmpeg cancellation test passed.
- `node --check` passed for backend source/test files.
- Five bundled MP4 sample clips verified at 4 seconds each.

## Release blockers that remain

- Flutterwave V4 payment contract/checkout/transaction verification/webhook activation/subscription renewal-cancellation reconciliation remain disabled pending official contract verification. No payment is taken or Pro entitlement activated.
- Firebase client configuration, Google OAuth settings and platform credential files must be supplied and tested against your project.
- Flutter/Dart SDK and Android build tools aren't installed here; no Flutter analyzer, web build, APK, Capacitor, iOS or device tests were run.
- Native Flutter host projects still require bootstrap, configuration, signing and device testing.
- PostgreSQL/Firebase integration tests and production migration/backup/restore tests were not run.
- The renderer remains a server FFmpeg pipeline with recipe approximations, not a full nonlinear editor engine: advanced transitions, true keyframes, masks, chroma key, PiP, stabilization, scene detection, background removal, captions, independent per-clip timing/layer audio, local offline video rendering and robust crash-resumable render queue remain unfinished.
- Trial anti-reset still needs platform attestation/App Check and operational abuse review. BYOK proxy and storage require privacy/security review and provider compatibility testing.
- Legal/privacy/subscription/refund/font/media licenses, observability, backups, accessibility, store packaging, signed release builds and final QA remain release tasks.

**This archive is improved and test-verified for the backend areas listed above, but it is not production-certified and billing remains deliberately fail-closed.**
