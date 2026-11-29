import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
ImageProvider imageProvider(String ref) => const AssetImage('');
VideoPlayerController videoController(String ref) => VideoPlayerController.networkUrl(Uri.parse(ref));
bool localExists(String ref) => false;
