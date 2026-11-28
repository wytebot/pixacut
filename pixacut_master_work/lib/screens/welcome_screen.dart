import 'package:flutter/material.dart';

class PixaCutMark extends StatelessWidget {
  const PixaCutMark({super.key, this.size = 58});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: const Color(0xFF101115), borderRadius: BorderRadius.circular(size * .25)),
    child: Center(child: CustomPaint(size: Size(size * .62, size * .62), painter: _MarkPainter())),
  );
}
class _MarkPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = size.width * .12..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(size.width*.10,size.height*.75)..lineTo(size.width*.45,size.height*.28)..lineTo(size.width*.90,size.height*.75)..lineTo(size.width*.90,size.height*.25)..lineTo(size.width*.55,size.height*.72)..lineTo(size.width*.10,size.height*.25);
    canvas.drawPath(path,p);
    final dot = Paint()..color = Colors.white..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size.width*.5,size.height*.5),size.width*.09,dot);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onStart});
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(24,24,24,30), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Spacer(),
      const PixaCutMark(size: 78), const SizedBox(height: 22),
      Text('Make it\nlook brilliant.', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, height: 1.04, letterSpacing: -1.4)),
      const SizedBox(height: 15), Text('A clean, powerful editor for your videos and images. Create freely, keep your originals safe, and make every frame yours.', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.5)),
      const SizedBox(height: 26),
      const _WelcomeBenefit(icon: Icons.layers_outlined, title: 'Edit without clutter', text: 'A focused workspace and tools that stay out of your way.'),
      const SizedBox(height: 13), const _WelcomeBenefit(icon: Icons.auto_awesome_outlined, title: 'Explore creative tools', text: 'Filters, effects and motion to build your own style.'),
      const SizedBox(height: 13), const _WelcomeBenefit(icon: Icons.folder_open_outlined, title: 'Pick up anytime', text: 'Your projects are saved locally on this device.'),
      const Spacer(),
      SizedBox(width: double.infinity, height: 56, child: FilledButton(onPressed: onStart, style: FilledButton.styleFrom(backgroundColor: dark ? Colors.white : const Color(0xFF111115), foregroundColor: dark ? Colors.black : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text('START EDITING', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .8)))),
      const SizedBox(height: 12), Center(child: Text('No account needed to get started', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))),
    ]))));
  }
}
class _WelcomeBenefit extends StatelessWidget {
  const _WelcomeBenefit({required this.icon, required this.title, required this.text});
  final IconData icon; final String title; final String text;
  @override Widget build(BuildContext context) => Row(children: [Container(width: 42,height:42,decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),child: Icon(icon)),const SizedBox(width: 12),Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:3),Text(text,style:Theme.of(context).textTheme.bodySmall?.copyWith(color:Theme.of(context).colorScheme.onSurfaceVariant))]))]);
}
