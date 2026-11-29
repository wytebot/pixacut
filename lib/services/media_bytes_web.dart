import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'media_store.dart';
Future<Uint8List?> readMediaBytes(String ref) async {final stored=MediaStore.bytes(ref);if(stored!=null)return stored;if(ref.startsWith('data:'))return base64Decode(ref.substring(ref.indexOf(',')+1));if(ref.startsWith('blob:')){try{final response=await web.fetch(ref.toJS).toDart;if(!response.ok)return null;final buffer=await response.arrayBuffer().toDart;return web.Uint8Array(buffer).toDart;}catch(_){return null;}}return null;}
void revokeBlobMedia(String ref){if(ref.startsWith('blob:'))web.URL.revokeObjectURL(ref);}
