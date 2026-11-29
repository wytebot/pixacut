import 'package:shared_preferences/shared_preferences.dart';
import '../models/project.dart';

class ProjectStore {
  static const _key = 'pixcut.projects.v1';
  Future<List<PixcutProject>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try { return PixcutProject.decodeList(raw)..sort((a,b) => b.updatedAt.compareTo(a.updatedAt)); }
    catch (_) { return []; }
  }
  Future<void> clear() async {final prefs=await SharedPreferences.getInstance();await prefs.remove(_key);}
  Future<void> save(List<PixcutProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, PixcutProject.encodeList(projects));
  }
}
