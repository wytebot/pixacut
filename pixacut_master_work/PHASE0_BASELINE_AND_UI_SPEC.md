# PixaCut Master Prompt — Phase 0 Baseline & UI Specification

Date: 2026-11-28
Source: `pixacut-capacitor-patched.zip`

## Environment baseline (actual command results)

| Check | Result |
|---|---|
| `flutter pub get` | **Not run:** Flutter executable missing (`flutter: command not found`, exit 127) |
| `flutter analyze` | **Not run:** Flutter executable missing (exit 127) |
| `flutter test` | **Not run:** Flutter executable missing (exit 127) |
| `flutter build web --release` | **Not run:** Flutter executable missing (exit 127) |
| Backend `npm test` | **27/27 pass** |
| `scripts/source-check.sh` | **Pass** (catalog/source/UX consistency checks) |
| `node --check backend/src/server.js` | Pass |
| `node --check backend/src/render.js` | Pass |
| `node --check web/pixcut-capacitor-bridge.js` | Pass |
| `capacitor/scripts/check-config.mjs` | **Fail as expected without configuration:** `PIX_API_BASE_URL is not set` (must provide HTTPS backend URL) |
| `bash -n capacitor/scripts/build-android.sh` | Pass |
| FFmpeg | Installed; backend tests ran actual render/filter cases |
| Docker | Not installed/available |
| Postgres/psql | Not installed/available |
| Android SDK/ADB/Gradle | Not installed/available |
| Capacitor node_modules | Not installed |
| Backend node_modules | Not installed in archive; tests ran with environment-provided dependency resolution |

Backend test names/outcomes: 27 pass, 0 fail, 0 skipped. This includes BYOK endpoint safety/response parsing, catalog mappings/counts, CORS, media signature validation, real image/video render, cancellation, sticker glyph support, FFmpeg recipe render coverage, and trial migration/source tests. Postgres-backed migrations are source-tested only; they were not executed against a real database.

## Source-only screen/route audit

This is a static code review, not a device usability test. `WORKS` means the source contains a coherent implementation and backend/source checks support it; it does not certify a Flutter build or device behavior.

| Screen/route | Status | Main actions | Findings |
|---|---|---|---|
| First-visit Welcome | Partial | Start editing | First-visit preference gate exists; visual/device behavior not verified. |
| Home / project history | Partial | New project, image edit, video edit, open, rename, duplicate, delete, refresh | Local project persistence wired; media/project duplication integrity and performance need Flutter tests. |
| Editor — no selection | Partial | Import, camera, audio, voiceover, text, overlay, stickers, filters, effects, canvas, more, AI, undo/redo, save, export | Several global operations are preview/editor state rather than per-clip NLE edits. Tool routing is implemented; build and end-to-end behavior unverified. |
| Editor — main video selection | Partial | Playback, seek ±5s, trim, split, speed, volume, adjust, crop, opacity, replace, filters/effects/animation, export | Current model is largely global edit-operation list; no full independent clip timeline. Preview/export parity is incomplete. |
| Editor — image selection | Partial | Crop, adjust, filters, effects, overlay, stickers, opacity, animation, replace, more | Image tools and renderer recipes exist, but parity/golden tests and compilation are missing. |
| Editor — text selection | Partial | Text edit, font, style, color, stroke, shadow, position, opacity | Text overlay is a single shared overlay, not independent multi-layer text timeline. |
| Editor — audio selection | Partial | Audio library/device import, trim, fade, equalizer, denoise, extract, voiceover | Some audio processing is wired; independent audio timeline model/mixing parity and real-device file tests missing. |
| Editor — overlay selection | Partial | Pick image/video, drag, scale, opacity, movement controls, remove | Overlay preview/model exists; export renderer does not yet implement full independent overlay clip compositing/timing. |
| Filters/effects/animations picker | Partial | Select, preview sample, adjust, apply, trial count | Catalog source/render recipes covered by backend tests; preview/export parity not guaranteed. Animation semantics are not a full clip-scoped in/out/loop model. |
| Sticker picker | Partial | Browse, add, adjust size/opacity/duration, drag, remove | Preview uses animation/glyphs; export mapping is monochrome/static and does not match full preview motion/art. |
| Sound library sheet | Partial | Openverse search, pagination, preview, add; device picker | Live Openverse/API network validation absent; audio import/render and picker tests unavailable. |
| AI assistant | Partial | BYOK text chat, prompt modes, copy, edit request/response, insert text response | Image/video modes are prompt-only, not generation. Only text BYOK request is executed. |
| Export progress dialog | Partial | Start/cancel, progress/status, error | Server renderer exists and backend render tests pass. Client large-file/base64 download path and device save/share not tested; renderer spec/parity incomplete. |
| Export settings | Partial | Social aspect, resolution, FPS, codec preference, save | Settings persist; actual codec/preset realization and export UI end-to-end not verified. |
| Menu | Partial | Navigate settings/tools/help/feedback/about/account/pro/billing/storage/export settings | Page navigation is source-wired. Some entries/pages are information placeholders or expose incomplete features. |
| Settings | Partial | Theme, autosave, haptics, low-memory preference, API base URL | Theme/autosave/haptics preferences wired. Low-memory setting is stored but adaptive throttling is not implemented. |
| Account | Partial / blocker | Google sign-in, sign-out, delete account | Web popup path exists; native APK popup is not suitable for WebView and native Firebase/OAuth config is absent. Authenticated trial/export flows blocked on APK. |
| Pro info | Partial / disabled | Trial counts, planned pricing, feature info | Checkout intentionally disabled; no purchase button. Page copy needs clear planned/unavailable framing. |
| Billing | Disabled | None | Payment is intentionally fail-closed; no working payment route/entitlement activation. |
| Provider config (BYOK) | Partial | Provider/endpoint/model/key, test request, save | Secure storage and text endpoint path exist; privacy logging and device-specific storage tests required. |
| Storage/cache | Partial | Inspect cache and clear | Cache clearing is wired, but clearing may orphan projects. Needs relink/impact confirmation and media-size tests. |
| Tools info | **Misleading / stale** | Expand tool category information | Lists tools not available (keyframes, speed curves, stabilization, captions, LUT/HSL, etc.) and 50 counts without qualification. Should be generated from actual supported tool registry or rewritten. |
| Help | Partial / stale | Quick-start, known limitations | Copy has known limitations but needs sync with current feature matrix and native flow. |
| Feedback | Placeholder | Read contact instructions | No submission or support endpoint. Remove action or implement a safe support path. |
| About | Partial | Read about app/licensing | No dependency/asset license audit or final legal details yet. |
| Privacy/Terms/legal pages | Placeholder | View legal text | Draft/placeholder notice; legal content must be completed and reviewed before public release. |

## Tool inventory — static status

### Source-wired tools (build/device unverified)
- Media import, camera photo capture, audio picker, voiceover recording
- Text overlay (single layer), font selection, style, color, stroke, shadow, position, opacity
- Image/video overlay picker and preview gestures; overlay size/opacity/move controls
- Sticker catalog/picker, scale/opacity/motion controls, drag in preview
- Filters, effects and animation catalog pickers with sample preview and adjustment sheets
- Canvas color, canvas/crop ratio, rotate, flip, crop
- Main-video trim/split/speed/volume/adjust/opacity/replace/playback/seek
- Audio import, audio trim, fade, equalizer, denoise, extract audio
- Undo/redo, recoverable main clip removal, split merge/restore, long-press reorder (main clips)
- Export settings, cloud export request/cancel/progress, AI text chat via BYOK

### Visible tools/pages that are unavailable or misleading and must be hidden/rewritten
- Chroma key, masks, keyframes, PiP/independent overlay export, speed curve, color curves, HSL, LUTs, stabilization, scene detection, background removal, auto captions, compression as an independent render operation, project settings as an editor operation.
- Pro purchase/checkout and verified entitlement activation.
- Native APK Google sign-in.
- Direct AI image/video generation, generation progress, generated asset download/import actions.
- Feedback submission endpoint.
- Full independent multi-track timeline, multi-text layers, independent per-clip effect/keyframe/timing model, transition system, template system, and speed-ramp editor.

## UI/UX proposal for approval (no UI code changed in Phase 0)

Design direction: clean, dark-neutral editor canvas, one restrained accent color, 8 px spacing grid, 48 px minimum interactive touch targets, concise icon-first controls with tiny labels above icons, no ads, and no duplicate/irrelevant controls. Keep the existing PixaCut identity; avoid copying CapCut branding/assets/layout pixel-for-pixel.

### Welcome
```text
┌────────────────────────────┐
│         PIXACUT            │
│   [brand illustration]     │
│ Edit videos. Make images.  │
│ Clean tools • No ads       │
│                            │
│       START EDITING        │
└────────────────────────────┘
```
Only shown once, then Home. Add skip/continue only if onboarding pages are added; current welcome is a single page.

### Home / projects
```text
┌────────────────────────────┐
│ PixaCut             [menu]│
│ Your projects              │
│ [ + Create new project ]   │
│ [ Image edit ] [Video edit]│
│ Recent                    │
│ [project card + thumbnail] │
│ [project card + ⋯ actions] │
└────────────────────────────┘
```
Project card actions: open, rename, duplicate, delete (confirm destructive action). Add empty/error/recovery states. Creation asks video/image only if needed; avoid redundant buttons.

### Editor — default/main clip
```text
┌────────────────────────────┐
│ ‹ Project    ✨ AI  ↶ ↷  ⤴ │
│                            │
│       PREVIEW CANVAS       │
│  selection handles when    │
│  overlay/text selected     │
│                            │
│ ‹ frame   ▶   frame ›  time│
│ ────────────────────────── │
│ TRACKS (scroll vertically) │
│ Main  [clip][clip][ + ]   │
│ Overlay [layer clips]      │
│ Text    [text layers]      │
│ Audio   [waveforms]        │
│ Stickers [items]           │
│ FX      [filter/effect]    │
│ ────────────────────────── │
│ [icon+small label toolbar] │
└────────────────────────────┘
```
Editor app-bar actions: back/project, AI assistant, undo, redo, save state, export. Preview controls: play/pause, frame-step, scrub/playhead. Timeline lane actions must only appear for the selected track/item. No fake tracks, unsupported controls, or tool dialog fallbacks.

### Context-sensitive toolbar
```text
Main clip:  Trim | Split | Speed | Volume | Adjust | Crop | Filters | Effects | Replace | More
Image:      Crop | Adjust | Filters | Effects | Overlay | Stickers | Opacity | Replace | More
Text:       Edit | Font | Style | Color | Stroke | Shadow | Position | Opacity | Delete
Overlay:    Move | Scale | Rotate | Opacity | Blend | Trim | Replace | Delete (only if implemented)
Audio:      Trim | Volume | Fade | EQ | Denoise | Extract | Replace | Delete
Sticker:    Move | Scale | Opacity | Duration/Motion (only if implemented) | Delete
```
Toolbar should be icon-led, with the tool name in small text above each icon. Use horizontally scrollable tool groups; selected tool is visibly active. More should contain only supported, contextual tools.

### Pickers
```text
┌────────────────────────────┐
│ Filters             [×]   │
│ search / category chips    │
│ [sample] [sample]         │
│ [sample] [sample]         │
│ tile: tiny preview + name │
│ FREE / PRO badge           │
│ tune icon opens adjustment│
└────────────────────────────┘
```
Picker tiles should use honest live/static preview labels, support tap-preview and apply explicitly (or keep a clear single-tap apply pattern), and expose adjustment control at the tile corner. Avoid a second sheet when adjustment can be a compact side/bottom panel. Pro trial state is visible without blocking preview.

### Adjustment panel (filter/effect/animation/sticker)
```text
┌────────────────────────────┐
│ Adjust: [selected item] [×]│
│ Strength / opacity / time  │
│ [sliders with live value] │
│ [Cancel]          [Apply] │
└────────────────────────────┘
```
The close/cancel icon collapses without applying. Parameters are category-specific; don't show irrelevant sliders. Animation must eventually use clip-scoped in/out/loop/duration and match renderer behavior.

### Overlay picker and controls
```text
┌────────────────────────────┐
│ Add overlay          [×]   │
│ Device media: images/videos│
│ [thumbnail grid]           │
└────────────────────────────┘
```
Selected media becomes an overlay layer; selection handles, touch-drag, pinch-scale, rotate, and movement-tool mode should operate on the selected overlay only. If renderer can't export an operation, don't expose it as export-capable.

### Export
```text
┌────────────────────────────┐
│ Export                    │
│ Preset / ratio            │
│ Resolution / FPS / codec  │
│ Estimated size / quota    │
│ [Export]                  │
│ progress • Cancel • Retry  │
│ clear actionable errors   │
└────────────────────────────┘
```
Export is server-rendered. Show only supported choices for the actual server FFmpeg configuration. Do not offer 4K/HEVC merely as saved preferences if the backend cannot honor them.

### Account / Pro
```text
Account: Google sign-in / profile / sign-out / delete
Pro: trial use summary, honest feature list, price only when billing
      is connected, no Subscribe action while disabled
```
Native Google sign-in uses Capacitor native credential -> Firebase credential exchange. Browser sign-in keeps popup. App Check and trial protections are required before relying on trial/exports.

### Settings
Theme, autosave, haptics, storage/cache with impact warning, API endpoint configuration (advanced only, validate HTTPS), privacy/legal, help. Remove or clearly mark nonfunctional “low-memory mode” until adaptive behavior is implemented.

### AI workspace
Keep a compact editor-integrated sparkle entry. For now it must be labeled **AI writing/editing assistant** (not image/video generator). Chat screen has clear mode chips, prompt input, generation indicator, copy/edit actions, and an “Insert into editor” action only for text responses. Image/video generation modes stay hidden/disabled until real provider jobs, output download, media validation and import actions exist end-to-end.

### Menu / secondary pages
Settings, Account, Help, Tools (generated from supported tools), Storage, Pro status (no upsell if disabled), Export settings. Feedback should be removed until an endpoint exists or implemented as a real mail/support link with a user-controlled handoff. Legal pages must be real reviewed documents before release.

## Recommended state-management / refactor decision

Use Flutter's built-in `ChangeNotifier` + `ListenableBuilder` for a lightweight, single state layer initially (no extra package), with feature folders for `editor/canvas`, `editor/timeline`, `editor/panels`, `editor/tools`, `export`, `auth`, `settings`. Move editor operations into a typed versioned project/track/clip model. Migrations must preserve old edit-operation JSON; never delete projects or media as part of schema migration. Use command objects for undo/redo.

## Approval gate

**Phase 0 is complete. No project code has been changed.** The baseline is documented and the proposed UI is ready for review. The master prompt explicitly requires approval of this UI spec before UI implementation. Approve the UI spec (or give changes) before Phase 1/implementation work continues.
