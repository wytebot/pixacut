import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
import 'media_store.dart';
import 'media_ref.dart';
ImageProvider imageProvider(String ref) {
  final bytes = MediaStore.bytes(ref);
  if (bytes != null) return MemoryImage(bytes);
  if (MediaRef.isDataUrl(ref)) return MemoryImage(base64Decode(ref.substring(ref.indexOf(',') + 1)));
  return const AssetImage('');
}
final Map<String,String> _urls = {};
String _blobUrl(String ref) {
  if (_urls.containsKey(ref)) return _urls[ref]!;
  final bytes = MediaStore.bytes(ref);
  if (bytes == null) return ref;
  final mime = MediaRef.mime(ref);
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url=web.URL.createObjectURL(blob); _urls[ref]=url; return url;
}
VideoPlayerController videoController(String ref) => VideoPlayerController.networkUrl(Uri.parse(_blobUrl(ref)));
bool localExists(String ref) => MediaStore.bytes(ref) != null || MediaRef.isDataUrl(ref);
void releaseVideoRef(String ref) { final url=_urls.remove(ref); if(url!=null) web.URL.revokeObjectURL(url); }
