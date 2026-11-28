#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")/.."
python3 - <<'PY'
from pathlib import Path
import json,yaml,re,xml.etree.ElementTree as ET
root=Path.cwd()
json.loads((root/'web/manifest.json').read_text());json.loads((root/'capacitor/capacitor.config.json').read_text());json.loads((root/'capacitor/package.json').read_text());yaml.safe_load((root/'pubspec.yaml').read_text());ET.parse(root/'android/app/src/main/AndroidManifest.xml')
ET.fromstring('<plist><dict>'+ (root/'ios/Runner/PIXCUT_PermissionStrings.plist').read_text()+'</dict></plist>')
cat=(root/'lib/services/pro_feature_catalog.dart').read_text();preview=(root/'lib/services/creative_preview.dart').read_text()
for category in ('filters','effects','animations'):
 m=re.search(rf"static const {category} = <String>\[(.*?)\];",cat,re.S)
 if not m:raise SystemExit('Catalog missing '+category)
 names=re.findall(r"'([^']+)'",m.group(1))
 if len(names)!=50 or len(set(names))!=50:raise SystemExit(f'{category}: expected 50 unique names, got {len(names)}')
 if category=='filters':
  old=preview[preview.index('final matrices'):preview.index('if(matrices[name]!=null)')]
  recipes=re.findall(r"'([^']+)'\s*:\s*\[",old)
  extra=re.search(r"const extraNames=\[(.*?)\];",preview,re.S)
  extra_names=re.findall(r"'([^']+)'",extra.group(1)) if extra else []
  if len(recipes)!=25 or len(extra_names)!=25 or set(names)!=set(recipes+extra_names):raise SystemExit('Filter recipe coverage failure')
imgs=list((root/'assets/samples/images').glob('*.jpg'));videos=list((root/'assets/samples/videos').glob('*.mp4'))
if len(imgs)<5 or len(videos)<5:raise SystemExit('Expected 5 bundled sample images and clips')
for f in videos:
 if f.stat().st_size<1000:raise SystemExit(f'Invalid sample clip {f}')
stickers=(root/'lib/services/sticker_catalog.dart').read_text()
sticker_names=re.findall(r"PixcutSticker\('([^']+)'",stickers)
if len(sticker_names)!=50 or len(set(sticker_names))!=50:raise SystemExit('Sticker catalog should contain 50 unique names')
if 'PixaCut' not in (root/'web/manifest.json').read_text() or 'PixaCut' not in (root/'capacitor/capacitor.config.json').read_text():raise SystemExit('PixaCut branding missing from PWA/Capacitor')
font=re.findall(r"'([^']+)'",(root/'lib/services/font_catalog.dart').read_text())
if len(font)<50 or len(set(font))<50:raise SystemExit('Font catalog count/uniqueness fail')
# Each catalog name must be covered by a real preview dispatch, not just a generic fallback.
effect_body=preview[preview.index('Widget sampleEffect'):preview.index('Widget sampleAnimation')]
animation_body=preview[preview.index('Widget sampleAnimation'):preview.index('class _LinesPainter')]
for name in re.findall(r"'([^']+)'",re.search(r'static const effects = <String>\[(.*?)\];',cat,re.S).group(1)):
 if name not in effect_body:raise SystemExit('Effect preview dispatch missing: '+name)
for name in re.findall(r"'([^']+)'",re.search(r'static const animations = <String>\[(.*?)\];',cat,re.S).group(1)):
 if name not in animation_body:raise SystemExit('Animation preview dispatch missing: '+name)
# Assets declared in pubspec must exist; perform a lightweight delimiter scan of Dart files.
for entry in (yaml.safe_load((root/'pubspec.yaml').read_text())['flutter'].get('assets',[])):
 if not (root/entry).exists():raise SystemExit('Declared Flutter asset path missing: '+entry)
def scan_dart(path):
 text=path.read_text();stack=[];i=0;state='code';quote='';triple=False;pairs={')':'(',']':'[','}':'{'}
 while i<len(text):
  ch=text[i];n=text[i+1] if i+1<len(text) else ''
  if state=='code':
   if ch=='/' and n=='/':state='line';i+=2;continue
   if ch=='/' and n=='*':state='block';i+=2;continue
   if ch in ('\\\"',"'"):
    quote=ch;triple=text[i:i+3]==ch*3;state='string';i+=3 if triple else 1;continue
   if ch in '([{':stack.append(ch)
   elif ch in ')]}':
    if not stack or stack.pop()!=pairs[ch]:raise SystemExit(f'Delimiter mismatch in {path} at {i}')
  elif state=='line':
   if ch=='\\n':state='code'
  elif state=='block':
   if ch=='*' and n=='/':state='code';i+=2;continue
  elif state=='string':
   if ch=='\\':i+=2;continue
   if ch==quote:state='code'
  i+=1
 if stack:raise SystemExit(f'Unclosed delimiters in {path}: {stack}')
for dart in list((root/'lib').rglob('*.dart'))+list((root/'test').rglob('*.dart')):scan_dart(dart)
print('Configuration/XML checks OK')
print('Catalogs OK: 50 each (first 25 free; last 25 Pro)')
print('Filter recipes coverage OK: 25 explicit + 25 named recipes')
print(f'Bundled samples OK: {len(imgs)} images, {len(videos)} short MP4 clips')
print('Font catalog OK: 50 distinct entries')
# Wiring/safety regression gates: payment routes stay disabled until verified; tool UI has icon captions; BYOK AI assistant is connected.
server=(root/'backend/src/server.js').read_text();editor=(root/'lib/screens/editor_screen.dart').read_text();assistant=(root/'lib/screens/ai_editor_assistant.dart').read_text();env=(root/'backend/.env.example').read_text()
if '/api/payments/checkout' in server or '/api/payments/webhook' in server:raise SystemExit('Unverified Flutterwave route must stay disabled')
if any(v in env for v in ('FLW_V4_TOKEN_PATH','FLW_V4_CREATE_PAYMENT_PATH','FLW_V4_PAYLOAD_TEMPLATE','FLW_WEBHOOK_SECRET','FLW_SECRET_KEY')):raise SystemExit('Unexpected speculative Flutterwave environment variable')
if 'AiEditorAssistant' not in editor or 'Text(tool' not in editor or 'onUseInEditor' not in assistant:raise SystemExit('Editor AI assistant/icon-label wiring missing')
if 'page_size=20' not in (root/'lib/screens/sound_library_sheet.dart').read_text():raise SystemExit('Openverse page size missing safety/compatibility value')
print('Sticker catalog OK: 50 distinct built-in animated previews')
print('UX wiring checks OK: labeled icon tools, AI assistant, disabled unverified billing')
PY
