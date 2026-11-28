import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'media_store.dart';
Future<http.MultipartFile> mediaMultipart(String ref,String filename,String mime) async {final b=MediaStore.bytes(ref)??(ref.startsWith('data:')?base64Decode(ref.substring(ref.indexOf(',')+1)):null);if(b==null||b.isEmpty)throw Exception('Media bytes not found in browser storage.');return http.MultipartFile.fromBytes('file',b,filename:filename,contentType:MediaType.parse(mime));}
