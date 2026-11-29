import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
RecordConfig voiceoverConfig() => const RecordConfig(encoder: AudioEncoder.aacLc);
Future<String> voiceoverPath() async {
  final dir = await getApplicationDocumentsDirectory();
  return '${dir.path}/pixcut-voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
}
