# PixaCut Audio & Billing wiring audit

## Implemented in source
- Sound-library bottom sheet with two tabs: PixaCut Sounds and Device Sounds.
- Openverse search query; CC0 license filter; 50 results/page; page navigation; text search; preview playback; download/add to project timeline.
- Device picker imports multiple audio files and stores browser-picked bytes in Hive-backed MediaStore.
- Adding any sound records an audio usage trial operation and project audio-track metadata.
- Backend public Openverse proxy (rate-limited) when API URL is configured; direct Openverse fallback in the client if backend base URL is absent.
- Firebase configuration in the project already initializes the Web Firebase app; account screen uses Google-only sign-in. No Analytics SDK initialization added.
- Flutterwave checkout initiation backend now reads FLW_CLIENT_ID and FLW_CLIENT_SECRET, requests OAuth token, uses configurable V4 payment endpoint/payload template, and returns hosted checkout URL. Billing page launches the checkout externally for monthly and annual plans.
- Webhook hash comparison uses FLW_SECRET_HASH / Flutterwave verification header.

## Important remaining billing blockers
- Current Flutterwave V4 contract could not be checked against official docs in this environment. The OAuth and payment payload template is configurable and should be validated in Flutterwave test mode before live use.
- Webhook is hash-checked but DOES NOT activate entitlements. Transaction verification, subscription lifecycle, renewals, cancellations, refunds, payment ledger/history, and idempotent entitlement activation are still incomplete and fail-closed.
- FLW_ENCRYPTION_KEY is documented as server-only; hosted checkout does not use it in this adapter. Do not expose FLW credentials to Flutter/web.
- No live checkout test was run because merchant credentials are not provided.

## Openverse sound licensing/technical notes
- The API is queried with license=cc0 and returned records are filtered to CC0 when using the public proxy.
- The client displays CC0 and creator metadata; attribution is not required by CC0 but source information is retained in search metadata.
- Download URLs and formats vary by record. Unsupported, unavailable, or failed downloads show a failure message.
- Openverse rate limits and API availability are external dependencies; pagination is capped at 100 pages and client search uses a 50-result page size.

## Checks
- `node --check backend/src/server.js` passed.
- Existing `npm test` suite: 15/15 passed (render/catalog/trial/AI/media tests).
- `scripts/source-check.sh` passed (catalog, sample media, config/XML checks).
- Flutter/Dart static analysis/build not run, per user request not to run Flutter builds.


## Follow-up UX + verification pass

Flutterwave speculative routes and extra V4 path/template/secret variables have been removed; the billing screen disables checkout. Openverse request page size is 20 and preview URL uses `preview_url` where returned; live endpoint couldn't be validated because DNS/network is unavailable. AI assistant UI is now wired to existing text-only BYOK chat with context, request-faithful instructions, copy/edit buttons and editable text-layer insertion; direct media generation remains unimplemented.
