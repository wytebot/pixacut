import 'dart:typed_data';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

class MediaStore {
  static const boxName = 'pixcut_media';
  static Future<String> save(Uint8List bytes, {String mime = 'application/octet-stream'}) async {
    final box = Hive.box(boxName);
    final id = const Uuid().v4();
    await box.put(id, bytes);
    return 'hive:$mime:$id';
  }
  static Uint8List? bytes(String ref) {
    if (!ref.startsWith('hive:')) return null;
    final box = Hive.box(boxName);
    final key = ref.split(':').last;
    final value = box.get(key);
    if (value is Uint8List) return value;
    if (value is List<int>) return Uint8List.fromList(value);
    return null;
  }
  static Future<void> remove(String ref) async {
    if (ref.startsWith('hive:')) await Hive.box(boxName).delete(ref.split(':').last);
  }
}
