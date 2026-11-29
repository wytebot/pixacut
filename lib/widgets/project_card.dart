import 'package:flutter/material.dart';
import '../models/project.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.project, required this.onTap, required this.onMore});
  final PixcutProject project;
  final VoidCallback onTap;
  final VoidCallback onMore;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
          Container(width: 88, height: 72, decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
            child: Icon(project.kind == 'image' ? Icons.image_outlined : Icons.movie_outlined, size: 30, color: scheme.onSurfaceVariant)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(project.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 4), Text(project.kind == 'image' ? 'Image project' : 'Video project', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 5), Text('Edited ${_relative(project.updatedAt)}', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          ])),
          IconButton(onPressed: onMore, icon: const Icon(Icons.more_horiz)),
        ])),
      ),
    );
  }
  String _relative(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}
