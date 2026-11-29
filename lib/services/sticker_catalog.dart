import 'package:flutter/material.dart';
import 'dart:math' as math;

class PixcutSticker {
  const PixcutSticker(this.name, this.glyph, this.motion, {this.pro=false});
  final String name, glyph, motion;
  final bool pro;
}

/// 50 original built-in emoji/glyph sticker choices. No downloaded assets,
/// copyright claims, network dependency or third-party sticker packs.
const pixcutStickers = <PixcutSticker>[
  PixcutSticker('Sparkles','✨','pulse'), PixcutSticker('Star','⭐','spin'), PixcutSticker('Heart','❤️','pulse'), PixcutSticker('Fire','🔥','rise'), PixcutSticker('Crown','👑','float'),
  PixcutSticker('Camera','📸','pop'), PixcutSticker('Film','🎞️','float'), PixcutSticker('Clapper','🎬','bounce'), PixcutSticker('Music','🎵','swing'), PixcutSticker('Headphones','🎧','pulse'),
  PixcutSticker('Sun','☀️','spin'), PixcutSticker('Moon','🌙','float'), PixcutSticker('Cloud','☁️','drift'), PixcutSticker('Rainbow','🌈','rise'), PixcutSticker('Lightning','⚡','shake'),
  PixcutSticker('Flower','🌸','pulse'), PixcutSticker('Rose','🌹','float'), PixcutSticker('Leaf','🍃','drift'), PixcutSticker('Butterfly','🦋','swing'), PixcutSticker('Cherry','🍒','pop'),
  PixcutSticker('Coffee','☕','bounce'), PixcutSticker('Cake','🎂','pop'), PixcutSticker('Pizza','🍕','spin'), PixcutSticker('Ice Cream','🍦','rise'), PixcutSticker('Champagne','🥂','swing'),
  PixcutSticker('Party','🎉','bounce',pro:true), PixcutSticker('Confetti','🎊','spin',pro:true), PixcutSticker('Balloon','🎈','float',pro:true), PixcutSticker('Gift','🎁','pop',pro:true), PixcutSticker('Diamond','💎','pulse',pro:true),
  PixcutSticker('Money','💸','drift',pro:true), PixcutSticker('Rocket','🚀','rise',pro:true), PixcutSticker('Airplane','✈️','drift',pro:true), PixcutSticker('Car','🏎️','shake',pro:true), PixcutSticker('Wave','🌊','swing',pro:true),
  PixcutSticker('Smile','😊','pulse',pro:true), PixcutSticker('Cool','😎','pop',pro:true), PixcutSticker('Love','😍','pulse',pro:true), PixcutSticker('Wow','🤩','spin',pro:true), PixcutSticker('Laugh','😂','shake',pro:true),
  PixcutSticker('Check','✅','pop',pro:true), PixcutSticker('Arrow','➡️','drift',pro:true), PixcutSticker('New','🆕','pulse',pro:true), PixcutSticker('Sale','🏷️','bounce',pro:true), PixcutSticker('Subscribe','🔔','shake',pro:true),
  PixcutSticker('Location','📍','bounce',pro:true), PixcutSticker('Time','⏰','spin',pro:true), PixcutSticker('Camera Flash','💥','pop',pro:true), PixcutSticker('Spark','💫','spin',pro:true), PixcutSticker('Ribbon','🎀','swing',pro:true),
];

Widget animatedSticker(PixcutSticker sticker, Animation<double> animation, {double size=42}) => AnimatedBuilder(animation: animation, builder: (context, _) {
  final t=animation.value;
  final pulse=1+.10* (0.5+0.5*math.sin(t*math.pi*2));
  final offset=Offset(0, -5*math.sin(t*math.pi*2));
  final angle=.12*math.sin(t*math.pi*2);
  Widget child=Text(sticker.glyph, style:TextStyle(fontSize:size, shadows:const[Shadow(color:Colors.black26,blurRadius:3,offset:Offset(1,2))]));
  switch(sticker.motion){
    case 'pulse': child=Transform.scale(scale:pulse,child:child);break;
    case 'spin': child=Transform.rotate(angle:t*6.283,child:child);break;
    case 'rise': child=Transform.translate(offset:Offset(0,-8*t),child:child);break;
    case 'float': case 'drift': child=Transform.translate(offset:offset,child:child);break;
    case 'pop': child=Transform.scale(scale:.7+.3*__elastic(t),child:child);break;
    case 'bounce': child=Transform.translate(offset:Offset(0,-9*math.sin(t*math.pi)),child:child);break;
    case 'swing': child=Transform.rotate(angle:angle,child:child);break;
    case 'shake': child=Transform.translate(offset:Offset(4*math.sin(t*25),0),child:child);break;
  }
  return child;
});
double __elastic(double t)=> t>=1?1:(1-math.sin(t*9))*t;
