# Capacitor wrapper (installed Android app, talks to your server)

Packages the Flutter **web** build as an Android app. The app still calls your PixaCut backend for sign-in, trials, entitlement, uploads and export.

## Build
```sh
cd capacitor
export PIX_API_BASE_URL=https://api.your-domain.com   # must be https and publicly reachable
npm install
npm run build:debug-apk      # sideload test: android/app/build/outputs/apk/debug/app-debug.apk
npm run build:release-aab    # Play Store bundle (configure signing in android/app/build.gradle first)
```
`scripts/build-android.sh` checks the API address, builds Flutter web with the address baked in and CanvasKit bundled (`--no-web-resources-cdn`; confirm the flag exists in your Flutter version), runs `cap sync`, patches the generated manifest (INTERNET, CAMERA, RECORD_AUDIO, optional camera/mic hardware, no cleartext) and runs Gradle. Use only `capacitor/android/`; the root `android/` folder is a separate native-Flutter host.

## Server settings required
In `backend/.env`: `CORS_ORIGINS` must include `https://localhost` (Android) and `capacitor://localhost` (iOS). Methods GET, POST, DELETE, OPTIONS are allowed (see `backend/src/cors.js`, tested in `backend/test/cors.test.js`).

## Firebase file
Put `google-services.json` in the project root (next to `pubspec.yaml`). The build script copies it to `capacitor/android/app/`. Its package name must be `com.pixacut.editor`, and the SHA-1/SHA-256 of both your debug and release keys must be registered in Firebase.

## Not done: Google sign-in
Firebase's web popup does not work inside an Android WebView. Add `@capacitor-firebase/authentication` (match your Capacitor major version), register `google-services.json` and your SHA-1/SHA-256, then sign in natively and pass the Google credential to the Firebase JS SDK. The Dart side (`menu_screen.dart`) still uses the popup flow, so sign-in, and therefore trials and export, will fail in the APK until this is wired.

## Other limits
- Export download is held in memory and base64-encoded before saving; long or 4K exports may run out of memory on low-end phones.
- Device ID uses web storage inside the WebView; clearing app data resets it. Play Integrity or App Check is still required for real one-device trial protection, and works best for Play-installed builds.
- Not built, run or device-tested here.
