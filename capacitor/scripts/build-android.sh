#!/usr/bin/env bash
# Usage: PIX_API_BASE_URL=https://api.example.com bash scripts/build-android.sh [debug|release]
# debug   -> app-debug.apk (sideload testing)
# release -> app-release.aab (Play Store); signing must be configured in android/app/build.gradle first.
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-debug}"
command -v flutter >/dev/null || { echo 'Flutter SDK required.' >&2; exit 1; }
command -v node >/dev/null || { echo 'Node 20+ required.' >&2; exit 1; }
node scripts/check-config.mjs
[ -d node_modules ] || npm install
(cd .. && flutter build web --release --no-web-resources-cdn --dart-define=PIX_API_BASE_URL="$PIX_API_BASE_URL")
[ -d android ] || npx cap add android
npx cap sync android
# Firebase config: keep google-services.json at the project root; copy it into the Capacitor Android app module.
if [ -f ../google-services.json ]; then cp ../google-services.json android/app/google-services.json
else echo 'WARNING: ../google-services.json not found; native Google sign-in will not work.' >&2; fi
# Patch the generated Capacitor manifest (idempotent): permissions, optional hardware, no cleartext, app label.
python3 - <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
perms=['android.permission.INTERNET','android.permission.CAMERA','android.permission.RECORD_AUDIO']
for perm in perms:
    tag=f'<uses-permission android:name="{perm}" />'
    if perm not in s:
        s=s.replace('</manifest>','    '+tag+'\n</manifest>',1)
for feat in ['android.hardware.camera','android.hardware.microphone']:
    if feat not in s:
        s=s.replace('</manifest>',f'    <uses-feature android:name="{feat}" android:required="false" />\n</manifest>',1)
if 'usesCleartextTraffic' not in s:
    s=s.replace('<application','<application android:usesCleartextTraffic="false"',1)
p.write_text(s)
PY
cd android
if [ "$mode" = release ]; then ./gradlew bundleRelease; echo 'AAB: android/app/build/outputs/bundle/release/app-release.aab'
else ./gradlew assembleDebug; echo 'APK: android/app/build/outputs/apk/debug/app-debug.apk'; fi
