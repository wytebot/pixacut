Future<String?> capacitorCapturePhoto() async => null;
Future<bool> capacitorIsAvailable() async => false;
Future<void> capacitorHapticLight() async {}

Future<bool> capacitorShareExport(String name,String mime,String base64Data) async => false;

Future<Map<String, dynamic>> capacitorGoogleSignIn() async => {'ok': false, 'error': 'not-available'};
Future<bool> capacitorGoogleSignOut() async => false;
