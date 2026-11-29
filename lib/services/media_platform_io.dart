import 'dart:io';
import 'dart:convert';
import 'media_ref.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
import 'media_store.dart';
ImageProvider imageProvider(String ref) {
  final bytes = MediaStore.bytes(ref);
  if (bytes != null) return MemoryImage(bytes);
  if (ref.startsWith('data:')) return MemoryImage(Uri.parse(ref).data!.contentAsBytes());
  return FileImage(File(ref));
}
String MediaStoreMime(String ref) => MediaRef.mime(ref);
VideoPlayerController videoController(String ref) {
  final bytes = MediaStore.bytes(ref);
  if (bytes != null) return VideoPlayerController.networkUrl(Uri.parse('data:${MediaStoreMime(ref)};base64,${base64Encode(bytes)}'));
  if (ref.startsWith('data:')) return VideoPlayerController.networkUrl(Uri.parse(ref));
  return VideoPlayerController.file(File(ref));
}
bool localExists(String ref) => MediaStore.bytes(ref) != null || ref.startsWith('data:') || File(ref).existsSync();
void releaseVideoRef(String ref) {}
