import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/project.dart';
import '../services/project_store.dart';
import '../widgets/project_card.dart';
import 'editor_screen.dart';
import 'menu_screen.dart';
import 'welcome_screen.dart';

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState() => _HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen> {
  final _store = ProjectStore();
  List<PixcutProject> _projects = [];
  bool _loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final p = await _store.load(); if (!mounted) return; setState(() { _projects = p; _loading = false; }); }
  Future<void> _create({String kind = 'video'}) async {
    final now = DateTime.now();
    final p = PixcutProject(id: const Uuid().v4(), title: kind == 'image' ? 'New image edit' : 'New video project', createdAt: now, updatedAt: now, kind: kind);
    setState(() { _projects.insert(0, p); }); await _store.save(_projects);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(project: p, onChanged: _persist)));
    _load();
  }
  Future<void> _persist(PixcutProject project) async { project.updatedAt = DateTime.now(); await _store.save(_projects); if (mounted) setState(() {}); }
  Future<void> _open(PixcutProject p) async { await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(project: p, onChanged: _persist))); _load(); }
  void _more(PixcutProject p) async {
    final action = await showModalBottomSheet<String>(context: context, showDragHandle: true, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Rename'), onTap: () => Navigator.pop(ctx, 'rename')),
      ListTile(leading: const Icon(Icons.copy_outlined), title: const Text('Duplicate'), onTap: () => Navigator.pop(ctx, 'duplicate')),
      ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: const Text('Delete project'), onTap: () => Navigator.pop(ctx, 'delete')),
    ])));
    if (!mounted || action == null) return;
    if (action == 'rename') { final ctrl = TextEditingController(text: p.title); final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Rename project'), content: TextField(controller: ctrl, autofocus: true), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Save'))])); if (value != null && value.isNotEmpty) p.title = value; }
    if (action == 'duplicate') { final now = DateTime.now(); _projects.insert(0, PixcutProject(id: const Uuid().v4(), title: '${p.title} copy', createdAt: now, updatedAt: now, mediaPaths: [...p.mediaPaths], kind: p.kind, appliedProFeatures: [...p.appliedProFeatures], exportBlockedFeatures: [...p.exportBlockedFeatures], audioPaths: [...p.audioPaths], editOperations: [...p.editOperations], redoOperations: [...p.redoOperations], removedMedia: [...p.removedMedia])); }
    if (action == 'delete') { final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete project?'), content: Text('Delete “${p.title}” from project history?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))])); if (ok == true) _projects.removeWhere((e) => e.id == p.id); }
    await _store.save(_projects); if (mounted) setState(() {});
  }
  @override Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(appBar: AppBar(title: const Row(mainAxisSize: MainAxisSize.min, children: [PixaCutMark(size: 27), SizedBox(width: 8), Text('PixaCut', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1))]), actions: [IconButton(tooltip: 'Menu', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MenuScreen())), icon: const Icon(Icons.menu))]),
      body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        Text('Your projects', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5), Text('Pick up where you left off.', style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 18),
        Card(child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => _create(), child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [Container(width: 46, height: 46, decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(14)), child: Icon(Icons.add, color: scheme.onPrimary)), const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Create new project', style: TextStyle(fontWeight: FontWeight.bold)), SizedBox(height: 3), Text('Start editing videos or images', style: TextStyle(fontSize: 12))])), const Icon(Icons.arrow_forward_ios, size: 16)])))),
        const SizedBox(height: 18),
        Row(children: [const Expanded(child: Text('Recent projects', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17))), Text('${_projects.length}', style: TextStyle(color: scheme.onSurfaceVariant))]), const SizedBox(height: 10),
        if (_projects.isEmpty) Container(padding: const EdgeInsets.symmetric(vertical: 34), child: Column(children: [Icon(Icons.video_library_outlined, size: 46, color: scheme.onSurfaceVariant), const SizedBox(height: 10), const Text('Your projects will appear here'), const SizedBox(height: 4), Text('Create your first project to get started.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12))]))
        else ..._projects.map((p) => ProjectCard(project: p, onTap: () => _open(p), onMore: () => _more(p))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _create(kind: 'image'), icon: const Icon(Icons.image_outlined), label: const Text('Image edit'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: () => _create(), icon: const Icon(Icons.video_collection_outlined), label: const Text('Video edit'))),
        ]),
      ])));
  }
}
