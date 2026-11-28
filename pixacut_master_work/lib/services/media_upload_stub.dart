import 'package:http/http.dart' as http;
Future<http.MultipartFile> mediaMultipart(String ref,String filename,String mime) async => http.MultipartFile.fromBytes('file',const [],filename:filename);
