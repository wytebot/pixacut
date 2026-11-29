import 'dart:typed_data';
import 'media_bytes_stub.dart' if (dart.library.io) 'media_bytes_io.dart' if (dart.library.js_interop) 'media_bytes_web.dart' as platform;
Future<Uint8List?> readMediaBytes(String ref) => platform.readMediaBytes(ref);
