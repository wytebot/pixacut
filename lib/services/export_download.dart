import 'export_download_stub.dart' if (dart.library.io) 'export_download_io.dart' if (dart.library.js_interop) 'export_download_web.dart' as platform;
Future<void> downloadShareUrl(String url,Map<String,String> headers,String filename)=>platform.downloadShareUrl(url,headers,filename);
