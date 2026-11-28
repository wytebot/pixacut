# PixaCut source audit and wiring update

## Changes in this update

- Renamed visible app branding to **PixaCut** in Flutter app title, home/welcome/menu/about copy, PWA metadata, and Capacitor app name. Capacitor package ID is `com.pixacut.editor`.
- Integrated the user-provided Firebase Web app options into Flutter Web startup. Native Firebase still requires Android/iOS Firebase app registrations and platform config files. The provided web API key is a public client key; restrict it by referrer and Firebase API.
- PWA web page loads the Capacitor bridge script.
- Capacitor bridge calls Camera for photo capture, Filesystem + Share to save/share exported bytes, and Haptics for light feedback. Photo picker, haptics and share calls are integrated from Flutter Web conditional adapters. Native video camera capture is not bridged in the Capacitor Web APK.
- Bootstrap script now generates Android/iOS hosts and patches Android INTERNET/CAMERA/RECORD_AUDIO permission declarations and app label; patches iOS display name and camera/microphone/photo-library descriptions.
- Timeline vertical scroll and lane order: MAIN, OVERLAY, AUDIO, STICKERS, FILTERS, EFFECTS, ANIMATIONS, RESTORE, SPLITS. Add-main-media button, long-press main clip reorder, recoverable deletion (restore by dragging to front/end targets), and split marker restore/merge drag are wired.
- Added 50 built-in sticker options. First 25 free; remaining 25 Pro trial. Premium sticker applications use the signed server trial category `stickers` and over-limit uses add export restrictions. Preview stickers animate, scale and drag, autosave on gesture end.
- Fact-checked sticker rendering: emoji glyphs were blank-square in FFmpeg's font renderer. Export now maps all 50 names to unique supported Noto Sans Symbols 2 glyphs. The rendered export is monochrome/static and differs from the emoji preview; sticker motion is preview-only.
- Added media opacity and text opacity target-specific operations and render behavior. Added audioTrim operation, per-track UI selection, and backend trim processing.
- BYOK backend endpoint checks HTTPS, allowlisted exact host, rejects credentials, IP/localhost, non-443 ports and redirects; bounds key/prompt/response size; normalizes provider text. BYOK text prompts are executed and response shown; no AI result is automatically converted to edit operations or sent with source media.
- Backend render operation safety limit raised to 5,000 (not unlimited). Existing media count limits remain.
- Added tests for BYOK endpoint safety, provider response extraction, sticker catalog/tier/glyph mapping, sticker rendering, audio trim, split markers, opacity, image/video export and all 150 filter/effect/animation recipes.

## Verification run

- `scripts/source-check.sh`: passed (catalog counts, sample assets, font list, sticker count, PWA/Capacitor branding/config and Dart delimiter scan).
- Shell syntax: `bash -n scripts/bootstrap-native-hosts.sh` passed.
- JavaScript syntax: `node --check` for backend render/server/AI provider and Capacitor bridge passed.
- Backend `npm test`: **15/15 passed**.
- FFmpeg tests executed actual image/video rendering, split cuts, audio trim/mixing, opacity, 50 stickers, and all creative recipes.
- Flutter/Dart analyzer and builds intentionally not run per user's request; Android/Capacitor/iOS device compatibility still not certified.

## Still not production-complete

- Flutterwave checkout, payment verification/webhook activation, renewals/reconciliation are disabled.
- Native Firebase configuration and OAuth client registration are still required; analytics is not initialized.
- Full independent text-layer system, PiP, layer-specific timing, keyframes, masks, chroma key, color curves/HSL/LUT, stabilization, scene detection, background removal, auto captions, speed curves, and audio split are not implemented.
- Video export applies current global operations across main media, not independent operation tracks per clip. Timeline rows are not a complete NLE timing/waveform/snap/keyframe engine.
- PWA/Capacitor runtime plugin availability, WebView camera/microphone permissions, file picker and share behavior require real device validation. No Flutter/APK/Capacitor build was run.
- Legal review, privacy policy finalization, asset/dependency licensing, release signing, crash reporting, observability, backups, migration and production security review remain.

This archive is a tested source update, not release certification.


## UX + safety pass (2026-11-28)

- Tool strip labels are now above their icon controls, with icons emphasized. More contains only tools wired to existing dialogs/actions. Removed unimplemented mask/chroma/keyframe/PiP/stabilization/caption/background-remove entries from the user-facing More menu; the Overlay lane add action explains that PiP/overlay rendering is unavailable rather than pretending to add an edit. Audio Split and text Animation were removed from their contexts because they did not edit independent tracks/text correctly. Canvas opens the actual canvas color dialog.
- Editor top bar has a sparkle AI assistant. Chat and image/video prompt modes use secure BYOK configuration, recent conversation context, and prompt-faithfulness instructions. The assistant blinks during requests. Each request/response can be copied or edited; responses have an edit-note action that inserts text as an editable text layer.
- Important limitation: AI execution remains text-chat only. Actual generated image/video jobs, generated media download, preview and drop-to-timeline action buttons are not implemented because BYOK providers are currently configured only for text-chat endpoints.
- Removed experimental Flutterwave checkout/webhook route code and unverified endpoint/template variables. Kept only FLW_CLIENT_ID, FLW_CLIENT_SECRET, FLW_ENCRYPTION_KEY and FLW_SECRET_HASH placeholders, unused until verified. Subscription page no longer has Subscribe buttons. Billing is disabled, fail-closed.
- Openverse search: request page size reduced to 20, preview field maps from `preview_url`, pages are calculated when metadata omits them, client imports are capped at 30 MB. Direct network access was unavailable, so this integration is source-reviewed but not live-validated.
- Validation: backend `npm test` 15/15 passed, `node --check` passed, source catalog check passed. Flutter/Dart compile and mobile/web device testing unavailable (SDK absent).

- Firebase: Web config is present and Google-only popup flow is source-wired; native auth is disabled until platform app files/OAuth client config exist.

## 2026-11-28 additional editor wiring
- Overlay picker now accepts image/video media (150 MB per item safety guard), records type, imports local media and loads looping muted video preview controllers.
- Overlay preview gestures support drag and pinch scale; timeline overlay clips now include a move/size/opacity control sheet, and long-press removes overlay clips.
- Filter strength now blends the filtered preview with the original image; filter/effect opacity settings are applied to preview. Catalog adjustment controls show category-specific controls rather than irrelevant generic controls.
- Media reference MIME/extensions include common 3GP, 3G2, MKV, AVI, MPEG, HEIC/HEIF/TIFF formats.
- Validation: source-check passed; backend 15/15 tests and Node syntax passed. Flutter/Dart SDK unavailable, so Dart compilation and device testing remain unverified.
