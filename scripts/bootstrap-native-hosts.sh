#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v flutter >/dev/null || { echo 'Flutter SDK required. Install Flutter first.' >&2; exit 1; }
manifest=android/app/src/main/AndroidManifest.xml
backup="$(mktemp)"
if [[ -f "$manifest" ]]; then cp "$manifest" "$backup"; fi
restore_manifest(){ if [[ -f "$backup" ]]; then mkdir -p "$(dirname "$manifest")"; cp "$backup" "$manifest"; rm -f "$backup"; fi; }
trap restore_manifest EXIT
flutter create --platforms=android,ios --org com.pixacut --project-name pixcut .
restore_manifest
trap - EXIT
# Set display name and insert narrowly-scoped permissions for camera/voice capture.
if [[ -f android/app/src/main/AndroidManifest.xml ]]; then
  python3 - <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text().replace('android:label="pixcut"','android:label="PixaCut"')
permissions=['android.permission.INTERNET','android.permission.CAMERA','android.permission.RECORD_AUDIO']
for perm in permissions:
    tag=f'<uses-permission android:name="{perm}" />'
    if tag not in s:
        s=s.replace('<application',tag+'\n    <application',1)
p.write_text(s)
PY
fi
# Set the iOS display name and camera/mic/photo-library privacy strings.
if [[ -f ios/Runner/Info.plist ]]; then
  python3 - <<'PY2'
from pathlib import Path
import plistlib
p=Path('ios/Runner/Info.plist')
with p.open('rb') as f: data=plistlib.load(f)
data['CFBundleDisplayName']='PixaCut'
data['NSCameraUsageDescription']='PixaCut uses the camera when you capture media for an edit.'
data['NSMicrophoneUsageDescription']='PixaCut uses the microphone when you record a voiceover.'
data['NSPhotoLibraryUsageDescription']='PixaCut lets you select media to edit.'
data['NSPhotoLibraryAddUsageDescription']='PixaCut can save exported media to your photo library.'
with p.open('wb') as f:plistlib.dump(data,f)
PY2
fi
flutter pub get
cat <<'MSG'
PixaCut native hosts generated.
Android: add google-services.json, apply Firebase Google Services plugin, configure SHA fingerprints and OAuth.
iOS: add GoogleService-Info.plist and merge ios/Runner/PIXCUT_PermissionStrings.plist into Runner/Info.plist.
Review the Android manifest permissions and app ID before building/releasing.
MSG
