import 'package:record/record.dart';
RecordConfig voiceoverConfig() => const RecordConfig(encoder: AudioEncoder.aacLc);
Future<String> voiceoverPath() async => 'pixcut-voiceover.m4a';
