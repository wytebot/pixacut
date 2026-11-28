import 'package:http/http.dart' as http;
import 'media_upload_stub.dart' if (dart.library.io) 'media_upload_io.dart' if (dart.library.js_interop) 'media_upload_web.dart' as platform;
Future<http.MultipartFile> mediaMultipart(String ref,String filename,String mime)=>platform.mediaMultipart(ref,filename,mime);
