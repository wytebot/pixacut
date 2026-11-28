import 'dart:js_interop';

@JS('PixaCutNative.capturePhoto')
external JSPromise<JSString?> _capturePhoto();
@JS('PixaCutNative.isCapacitor')
external JSBoolean _isCapacitor();
@JS('PixaCutNative.hapticLight')
external JSPromise<JSAny?> _hapticLight();
@JS('PixaCutNative.shareExport')
external JSPromise<JSBoolean> _shareExport(JSString name, JSString mime, JSString base64Data);

Future<String?> capacitorCapturePhoto() async {
  try { final result=await _capturePhoto().toDart; return result?.toDart; } catch (_) { return null; }
}
Future<bool> capacitorIsAvailable() async { try{return _isCapacitor().toDart;}catch(_){return false;} }
Future<void> capacitorHapticLight() async { try{await _hapticLight().toDart;}catch(_){} }

@JS('PixaCutNative.googleSignIn')
external JSPromise<JSAny?> _googleSignIn();
@JS('PixaCutNative.googleSignOut')
external JSPromise<JSBoolean> _googleSignOut();

Future<Map<String, dynamic>> capacitorGoogleSignIn() async {
  try {
    final raw = await _googleSignIn().toDart;
    if (raw == null) return {'ok': false, 'error': 'empty-result'};
    final decoded = raw.dartify();
    if (decoded is Map) return decoded.map((key, value) => MapEntry(key.toString(), value));
    return {'ok': false, 'error': 'invalid-result'};
  } catch (_) { return {'ok': false, 'error': 'bridge-error'}; }
}
Future<bool> capacitorGoogleSignOut() async {
  try { return (await _googleSignOut().toDart).toDart; } catch (_) { return false; }
}
