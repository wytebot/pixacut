import 'package:record/record.dart';
RecordConfig voiceoverConfig() => const RecordConfig(encoder: AudioEncoder.opus);
Future<String> voiceoverPath() async => 'pixcut-voice-${DateTime.now().millisecondsSinceEpoch}.webm';
