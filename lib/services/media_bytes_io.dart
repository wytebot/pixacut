import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'media_store.dart';
Future<Uint8List?> readMediaBytes(String ref) async {final stored=MediaStore.bytes(ref);if(stored!=null)return stored;if(ref.startsWith('data:'))return base64Decode(ref.substring(ref.indexOf(',')+1));try{return await File(ref).readAsBytes();}catch(_){return null;}}
