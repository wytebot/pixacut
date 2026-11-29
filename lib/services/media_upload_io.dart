import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'media_store.dart';
Future<http.MultipartFile> mediaMultipart(String ref,String filename,String mime) async {final bytes=MediaStore.bytes(ref);if(bytes!=null)return http.MultipartFile.fromBytes('file',bytes,filename:filename,contentType:MediaType.parse(mime));if(ref.startsWith('data:')){final b=Uri.parse(ref).data!.contentAsBytes();return http.MultipartFile.fromBytes('file',b,filename:filename,contentType:MediaType.parse(mime));}return http.MultipartFile.fromPath('file',ref,filename:filename,contentType:MediaType.parse(mime));}
