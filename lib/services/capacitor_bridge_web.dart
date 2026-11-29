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
