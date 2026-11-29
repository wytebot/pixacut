import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'pro_feature_catalog.dart';

/// An original, deterministic sample scene used by all catalog preview cards.
/// It is not a stock photograph; effects are demonstrated against the same scene.
class PixcutSampleArtwork extends StatelessWidget {
  const PixcutSampleArtwork({super.key});
  @override
  Widget build(BuildContext context) => const CustomPaint(painter: _SamplePainter(), child: SizedBox.expand());
}

/// Copyright-safe bundled sample scenes used as randomly varied catalog thumbnails.
class PixcutRandomSampleArtwork extends StatelessWidget {
  const PixcutRandomSampleArtwork({super.key, this.seed=0, this.fit=BoxFit.cover});
  final int seed; final BoxFit fit;
  static const assets=[
    'assets/samples/images/coastal_sunset.jpg','assets/samples/images/neon_city.jpg',
    'assets/samples/images/botanical.jpg','assets/samples/images/alpine_lake.jpg',
    'assets/samples/images/abstract_studio.jpg',
  ];
  @override Widget build(BuildContext context)=>Image.asset(assets[seed.abs()%assets.length],fit:fit, errorBuilder:(c,e,s)=>const PixcutSampleArtwork());
}


class PixcutSampleVideo extends StatefulWidget {
  const PixcutSampleVideo({super.key,required this.index}); final int index;
  @override State<PixcutSampleVideo> createState()=>_PixcutSampleVideoState();
}
class _PixcutSampleVideoState extends State<PixcutSampleVideo> {
  VideoPlayerController? _controller;
  static const clips=['coastal_sunset','neon_city','botanical','alpine_lake','abstract_studio'];
  @override void initState(){super.initState();final name=clips[widget.index.abs()%clips.length];_controller=VideoPlayerController.asset('assets/samples/videos/$name.mp4')..initialize().then((_) {if(!mounted)return;_controller!..setLooping(true)..setVolume(0)..play();setState((){});}).catchError((_){});}
  @override void dispose(){_controller?.dispose();super.dispose();}
  @override Widget build(BuildContext context){final c=_controller;if(c==null||!c.value.isInitialized)return PixcutRandomSampleArtwork(seed:widget.index);return ClipRRect(borderRadius:BorderRadius.circular(8),child:VideoPlayer(c));}
}


class _SamplePainter extends CustomPainter {
  const _SamplePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w=size.width, h=size.height;
    canvas.drawRect(Offset.zero & size, Paint()..shader=const LinearGradient(colors:[Color(0xff192c4a),Color(0xffe18c68),Color(0xfff4d79a)],begin:Alignment.topCenter,end:Alignment.bottomCenter).createShader(Offset.zero & size));
    final sun=Paint()..color=const Color(0xffffe4a1);
    canvas.drawCircle(Offset(w*.72,h*.28),math.min(w,h)*.105,sun);
    final mountain=Paint()..color=const Color(0xff5c647e);
    final p=Path()..moveTo(0,h*.64)..lineTo(w*.23,h*.36)..lineTo(w*.38,h*.55)..lineTo(w*.57,h*.31)..lineTo(w*.78,h*.62)..lineTo(w,h*.43)..lineTo(w,h)..lineTo(0,h)..close();
    canvas.drawPath(p,mountain);
    canvas.drawPath(Path()..moveTo(0,h*.76)..lineTo(w*.3,h*.58)..lineTo(w*.5,h*.74)..lineTo(w*.72,h*.53)..lineTo(w,h*.73)..lineTo(w,h)..lineTo(0,h)..close(),Paint()..color=const Color(0xff293d4c));
    final water=Paint()..shader=LinearGradient(colors:[const Color(0xffe19c78).withOpacity(.65),const Color(0xff253c57)],begin:Alignment.topCenter,end:Alignment.bottomCenter).createShader(Rect.fromLTWH(0,h*.7,w,h*.3));
    canvas.drawRect(Rect.fromLTWH(0,h*.7,w,h*.3),water);
    final lines=Paint()..color=const Color(0xffffd49a).withOpacity(.4)..strokeWidth=1;
    for(var i=0;i<9;i++){final y=h*(.73+i*.025);canvas.drawLine(Offset(w*.48,y),Offset(w*.88,y),lines);}
    // A small silhouetted foreground subject makes color and contrast differences easy to judge.
    final person=Paint()..color=const Color(0xff10151d);
    canvas.drawCircle(Offset(w*.34,h*.63),w*.035,person);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.31,h*.66,w*.06,h*.19),Radius.circular(w*.025)),person);
    canvas.drawLine(Offset(w*.32,h*.82),Offset(w*.29,h*.94),person..strokeWidth=w*.025..strokeCap=StrokeCap.round);
    canvas.drawLine(Offset(w*.36,h*.82),Offset(w*.39,h*.94),person..strokeWidth=w*.025..strokeCap=StrokeCap.round);
  }
  @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false;
}

/// Preview-only filter recipes. These are intentionally clearly labeled as
/// approximations: export/render color processing will need its own backend.
ColorFilter? sampleFilter(String name) {
  final matrices=<String,List<double>>{
    'Warm Cinema':[1.08,.03,0,0,4, .02,1.01,0,0,1, 0,0,.92,0,-3, 0,0,0,1,0],
    'Cool Cinema':[.94,0,.04,0,0, 0,.98,.03,0,1, .02,.03,1.08,0,3, 0,0,0,1,0],
    'Golden Hour':[1.12,.04,0,0,5, .02,1.04,0,0,3, 0,0,.88,0,-3, 0,0,0,1,0],
    'Soft Pastel':[.92,.04,.02,0,12, .02,.94,.02,0,12, .02,.02,.94,0,12, 0,0,0,1,0],
    'Vintage Film':[.9,.04,.02,0,8, .02,.9,.02,0,4, .02,.03,.84,0,2, 0,0,0,1,0],
    'Mono Noir':[.2126,.7152,.0722,0,0, .2126,.7152,.0722,0,0, .2126,.7152,.0722,0,0, 0,0,0,1,0],
    'High Contrast':[1.25,0,0,0,-20, 0,1.25,0,0,-20, 0,0,1.25,0,-20, 0,0,0,1,0],
    'Matte Fade':[.82,.04,.02,0,22, .02,.84,.02,0,18, .02,.02,.82,0,18, 0,0,0,1,0],
    'Clean Studio':[1.04,0,0,0,2, 0,1.04,0,0,2, 0,0,1.04,0,2, 0,0,0,1,0],
    'Dream Glow':[1.03,.02,.04,0,8, .02,1.02,.04,0,8, .03,.02,1.05,0,10, 0,0,0,1,0],
    'Sunset Boost':[1.1,.03,0,0,3, .03,1.02,0,0,1, 0,0,.88,0,-2, 0,0,0,1,0],
    'Ocean Blue':[.9,0,.04,0,0, 0,.98,.04,0,0, .03,.04,1.12,0,4, 0,0,0,1,0],
    'Forest Green':[.94,.02,0,0,0, 0,1.08,.02,0,2, 0,.03,.92,0,0, 0,0,0,1,0],
    'Rose Tint':[1.02,.03,0,0,4, .02,.94,.02,0,1, 0,0,.94,0,2, 0,0,0,1,0],
    'Amber Grain':[1.08,.02,0,0,4, .02,.96,0,0,0, 0,0,.82,0,-2, 0,0,0,1,0],
    'Silver Screen':[.92,.92,.92,0,3, .92,.92,.92,0,3, .92,.92,.92,0,3, 0,0,0,1,0],
    'Night Neon':[1.12,0,.06,0,0, 0,.94,.04,0,0, .04,0,1.1,0,4, 0,0,0,1,0],
    'Lush Portrait':[1.03,.02,0,0,3, .02,1.04,0,0,2, 0,.02,.98,0,2, 0,0,0,1,0],
    'Muted Earth':[.88,.04,.02,0,4, .02,.9,.02,0,4, .02,.02,.84,0,3, 0,0,0,1,0],
    'Crisp Detail':[1.14,0,0,0,-7, 0,1.14,0,0,-7, 0,0,1.14,0,-7, 0,0,0,1,0],
    'Retro 90s':[1.05,.02,0,0,3, .02,.94,0,0,2, 0,0,.9,0,1, 0,0,0,1,0],
    'Polaroid':[.94,.03,0,0,12, .02,.92,0,0,9, 0,0,.84,0,6, 0,0,0,1,0],
    'Cloud Soft':[.94,.02,.02,0,10, .02,.94,.02,0,10, .02,.02,.94,0,10, 0,0,0,1,0],
    'Moody Slate':[.86,0,.02,0,-3, 0,.9,.02,0,0, .02,.02,.98,0,3, 0,0,0,1,0],
    'Bright Pop':[1.16,0,0,0,5, 0,1.16,0,0,5, 0,0,1.16,0,5, 0,0,0,1,0],
  };
  if(matrices[name]!=null)return ColorFilter.matrix(matrices[name]!);
  const extraNames=['Arctic Glass','Cobalt Night','Peach Skin','Sage Calm','Lavender Haze','Desert Dust','Tokyo Neon','Bleach Bypass','Copper Tone','Blue Hour','Soft Focus','Rich Shadow','Editorial','Creamy Highlights','Teal & Orange','Faded Memories','Candy Color','Film Negative','Autumn Leaves','Spring Bloom','Deep Ocean','Rainy Day','Candlelight','Minimal Gray','Rose Gold'];
  final i=extraNames.indexOf(name);if(i<0)return null;
  const palettes=[
    [.88,1.02,1.16],[.72,.84,1.22],[1.14,.94,.84],[.86,1.12,.9],[1.03,.92,1.15],[1.14,.96,.78],[1.08,.84,1.16],[.92,.9,.86],[1.12,.96,.82],[.82,.9,1.18],
    [1.02,1.02,1.02],[.88,.88,.98],[1.04,1.02,1.0],[1.1,1.08,1.04],[1.06,.94,.9],[.88,.9,.86],[1.12,1.06,1.14],[.96,.96,.96],[1.12,1.0,.86],[.94,1.1,.92],
    [.82,.92,1.12],[.88,.96,1.08],[1.16,1.04,.88],[.96,.96,.96],[.88,1.14,1.02],[1.12,.98,1.02],
  ];
  final v=palettes[i];final contrast= i%5==0?1.08:i%5==1?.94:1.0;final bias=(i%4-1.5)*3.0;
  return ColorFilter.matrix([v[0]*contrast,0,0,0,bias,0,v[1]*contrast,0,0,bias,0,0,v[2]*contrast,0,bias,0,0,0,1,0]);
}

Widget sampleEffect(Widget child, String name) {
  Widget overlay(Widget layer)=>Stack(fit:StackFit.expand,children:[child,IgnorePointer(child:layer)]);
  switch(name){
    case 'Soft Blur': case 'Motion Blur': case 'Radial Blur': case 'Frosted Glass':
      final sigma=name=='Soft Blur'?2.2:name=='Motion Blur'?5.5:name=='Radial Blur'?3.6:1.8;
      return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:sigma,sigmaY:name=='Motion Blur'?1.3:sigma),child:child);
    case 'Vignette': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(colors:[Colors.transparent,Color(0xaa000000)],stops:[.5,1]))));
    case 'Scan Lines': return overlay(CustomPaint(painter:_LinesPainter()));
    case 'Light Leak': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(-.85,-.8),radius:1.3,colors:[Color(0x88ff7a24),Colors.transparent]))));
    case 'Lens Flare': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(center:Alignment(-.45,-.3),radius:.4,colors:[Color(0x99ffffff),Color(0x44fff1c5),Colors.transparent]))));
    case 'Glow': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(colors:[Color(0x55ffffff),Colors.transparent]))));
    case 'Pixelate': return overlay(CustomPaint(painter:_PixelPainter()));
    case 'Film Grain': case 'Dust': return overlay(CustomPaint(painter:_SpecklePainter(dust:name=='Dust')));
    case 'Bokeh': return overlay(CustomPaint(painter:_BokehPainter()));
    case 'Prism': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0x3347ffff),Colors.transparent,Color(0x33ff44aa)],begin:Alignment.topLeft,end:Alignment.bottomRight))));
    case 'Halftone': return overlay(CustomPaint(painter:_HalftonePainter()));
    case 'Chromatic Shift': return ColorFiltered(colorFilter:const ColorFilter.matrix([1,0,0,0,4,0,1,0,0,0,0,0,1,0,-4,0,0,0,1,0]),child:child);
    case 'Glitch': return overlay(CustomPaint(painter:_GlitchPainter()));
    case 'Ripple': return overlay(CustomPaint(painter:_RipplePainter()));
    case 'Wave Warp': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:1.3,sigmaY:2.2),child:child);
    case 'Sharpen': return ColorFiltered(colorFilter:const ColorFilter.matrix([1.15,0,0,0,-7,0,1.15,0,0,-7,0,0,1.15,0,-7,0,0,0,1,0]),child:child);
    case 'Edge Sketch': return ColorFiltered(colorFilter:const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]),child:child);
    case 'Color Splash': return ColorFiltered(colorFilter:const ColorFilter.matrix([1.2,0,0,0,0,0,1.2,0,0,0,0,0,1.2,0,0,0,0,0,1,0]),child:child);
    case 'Shadow Depth': return DecoratedBox(decoration:const BoxDecoration(boxShadow:[BoxShadow(color:Colors.black54,blurRadius:12,offset:Offset(3,5))]),child:child);
    case 'Glow Trails': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0x22ff00dd),Colors.transparent,Color(0x2244ffff)]))));
    case 'Miniature': return Stack(fit:StackFit.expand,children:[ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:2.4,sigmaY:2.4),child:child),const Align(alignment:Alignment.center,child:FractionallySizedBox(height:.35,child:DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Colors.transparent,Color(0x22000000),Colors.transparent])))))]);
    case 'Posterize': return ColorFiltered(colorFilter:const ColorFilter.matrix([1.1,0,0,0,-30,0,1.1,0,0,-30,0,0,1.1,0,-30,0,0,0,1,0]),child:child);
    case 'Solarize': return ColorFiltered(colorFilter:const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]),child:child);
    case 'Emboss': return ColorFiltered(colorFilter:const ColorFilter.matrix([.8,.1,0,0,20,.1,.8,.1,0,20,0,.1,.8,0,20,0,0,0,1,0]),child:child);
    case 'Invert': return ColorFiltered(colorFilter:const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]),child:child);
    case 'Thermal Map': return ColorFiltered(colorFilter:const ColorFilter.matrix([1.4,-.3,0,0,10,0,.8,.2,0,0,-.2,.2,1.4,0,10,0,0,0,1,0]),child:child);
    case 'Night Vision': return ColorFiltered(colorFilter:const ColorFilter.matrix([.1,.4,.1,0,0,.1,1.1,.1,0,15,.1,.4,.1,0,0,0,0,0,1,0]),child:child);
    case 'Noise': return overlay(CustomPaint(painter:_NoisePainter()));
    case 'Double Exposure': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0x3388ffff),Color(0x33ff88aa)]))));
    case 'Mirror': return Transform.flip(flipX:true,child:child);
    case 'Kaleidoscope': return overlay(CustomPaint(painter:_KaleidoscopeApproxPainter()));
    case 'Swirl': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:1.6,sigmaY:1.6),child:child);
    case 'Liquify Preview': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:2,sigmaY:1),child:child);
    case 'Dream Blur': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:3,sigmaY:3),child:child);
    case 'Bloom': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:RadialGradient(colors:[Color(0x55ffffff),Colors.transparent]))));
    case 'Lens Distortion': return overlay(CustomPaint(painter:_LensRingPainter()));
    case 'Fish Eye': return ClipOval(child:Transform.scale(scale:1.22,child:child));
    case 'Tunnel': return overlay(CustomPaint(painter:_TunnelPainter()));
    case 'Water Reflection': return overlay(const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Color(0x4477ccff)]))));
    case 'Paper Texture': return overlay(CustomPaint(painter:_SpecklePainter(dust:true)));
    case 'Old TV': return overlay(CustomPaint(painter:_OldTvPainter()));
    case 'VHS': return overlay(CustomPaint(painter:_VhsPainter()));
    case '3D Anaglyph': return ColorFiltered(colorFilter:const ColorFilter.matrix([1,0,0,0,12,0,1,0,0,0,0,0,1,0,-12,0,0,0,1,0]),child:child);
    case 'Soft Focus': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:1.8,sigmaY:1.8),child:child);
    case 'Color Bleed': return ColorFiltered(colorFilter:const ColorFilter.matrix([1.1,.08,0,0,8,.08,1.0,0,0,3,0,.08,1.1,0,8,0,0,0,1,0]),child:child);
    case 'Comic': return overlay(CustomPaint(painter:_HalftonePainter()));
    case 'Oil Paint Preview': return ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:1.4,sigmaY:1.4),child:child);
    default:return child;
  }
}

Widget sampleAnimation(Widget child,String name,Animation<double> animation){
  return AnimatedBuilder(animation:animation,builder:(context,_){final t=animation.value;final eased=Curves.easeInOut.transform(t);double scale=1,opacity=1,rotation=0;Offset shift=Offset.zero;
    switch(name){
      case 'Fade In': opacity=t;break; case 'Fade Out':opacity=1-t;break;
      case 'Zoom In':scale=.35+.65*eased;break;case 'Zoom Out':scale=1.65-.65*eased;break;
      case 'Slide Left':shift=Offset(-.65*eased,0);break;case 'Slide Right':shift=Offset(.65*eased,0);break;
      case 'Slide Up':shift=Offset(0,-.65*eased);break;case 'Slide Down':shift=Offset(0,.65*eased);break;
      case 'Pop':scale=.7+.3*Curves.elasticOut.transform(t);break;case 'Bounce':shift=Offset(0,-.18*math.sin(t*math.pi));break;
      case 'Rotate In':rotation=-math.pi/2*(1-eased);break;case 'Rotate Out':rotation=math.pi/2*eased;break;
      case 'Blur In':opacity=t;break;case 'Blur Out':opacity=1-t;break;
      case 'Pulse':scale=1+.08*math.sin(t*math.pi*2);break;case 'Shake':shift=Offset(math.sin(t*math.pi*8)*.06,0);break;
      case 'Wipe Left':case 'Wipe Right':case 'Wipe Up':case 'Wipe Down':opacity=t;scale=.98;break;
      case 'Swing':rotation=.15*math.sin(t*math.pi*2);break;case 'Flip X':scale=(2*t-1).abs();break;case 'Flip Y':scale=(2*t-1).abs();break;
      case 'Drift':shift=Offset(.06*math.sin(t*math.pi*2),.04*math.cos(t*math.pi*2));break;
      case 'Spring Reveal':scale=Curves.elasticOut.transform(t).clamp(.1,1.4).toDouble();break;
    }
    Widget animated=Transform.translate(offset:shift*60,child:Transform.rotate(angle:rotation,child:Transform.scale(scale:scale,child:child)));
    if(name=='Flip X') animated=Transform.scale(scaleX:2*t-1,scaleY:1,child:child);
    if(name=='Flip Y') animated=Transform.scale(scaleX:1,scaleY:2*t-1,child:child);
    if(name=='Wipe Left') animated=ClipRect(child:Align(alignment:Alignment.centerRight,widthFactor:t,child:animated));
    if(name=='Wipe Right') animated=ClipRect(child:Align(alignment:Alignment.centerLeft,widthFactor:t,child:animated));
    if(name=='Wipe Up') animated=ClipRect(child:Align(alignment:Alignment.bottomCenter,heightFactor:t,child:animated));
    if(name=='Wipe Down') animated=ClipRect(child:Align(alignment:Alignment.topCenter,heightFactor:t,child:animated));
    if(name=='Blur In') animated=ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:(1-t)*7,sigmaY:(1-t)*7),child:animated);
    if(name=='Blur Out') animated=ImageFiltered(imageFilter:ImageFilter.blur(sigmaX:t*7,sigmaY:t*7),child:animated);
    switch(name){
      case 'Reveal Circle': animated=ClipPath(clipper:_CircleRevealClipper(t),child:child);break;
      case 'Reveal Vertical': animated=ClipRect(child:Align(alignment:Alignment.center,heightFactor:t,child:child));break;
      case 'Reveal Horizontal': animated=ClipRect(child:Align(alignment:Alignment.center,widthFactor:t,child:child));break;
      case 'Drop In': shift=Offset(0,-.7*(1-eased));animated=Transform.translate(offset:shift*60,child:child);break;
      case 'Rise In': shift=Offset(0,.7*(1-eased));animated=Transform.translate(offset:shift*60,child:child);break;
      case 'Fall Out': shift=Offset(0,.7*eased);animated=Transform.translate(offset:shift*60,child:child);opacity=1-t;break;
      case 'Swoop Left': shift=Offset(.7*(1-eased),-.25*(1-eased));animated=Transform.translate(offset:shift*60,child:Transform.rotate(angle:-.2*(1-eased),child:child));break;
      case 'Swoop Right': shift=Offset(-.7*(1-eased),-.25*(1-eased));animated=Transform.translate(offset:shift*60,child:Transform.rotate(angle:.2*(1-eased),child:child));break;
      case 'Elastic': scale=Curves.elasticOut.transform(t).clamp(.2,1.5).toDouble();animated=Transform.scale(scale:scale,child:child);break;
      case 'Heartbeat': scale=1+.09*math.sin(t*math.pi*4);animated=Transform.scale(scale:scale,child:child);break;
      case 'Flash': opacity=(t<.2?1:t<.4?0.25:t<.6?1:t<.8?.25:1);break;
      case 'Flicker': opacity=.55+.45*math.sin(t*math.pi*18).abs();break;
      case 'Jelly': scale=1+.05*math.sin(t*math.pi*5);rotation=.08*math.sin(t*math.pi*4);animated=Transform.rotate(angle:rotation,child:Transform.scale(scale:scale,child:child));break;
      case 'Tada': scale=1+.1*math.sin(t*math.pi*4);rotation=.12*math.sin(t*math.pi*6);animated=Transform.rotate(angle:rotation,child:Transform.scale(scale:scale,child:child));break;
      case 'Rubber Band': scale=1+.12*math.sin(t*math.pi*2);animated=Transform.scale(scale:scale,child:child);break;
      case 'Tilt In': rotation=-.18*(1-eased);animated=Transform.rotate(angle:rotation,child:child);break;
      case 'Tilt Out': rotation=.18*eased;animated=Transform.rotate(angle:rotation,child:child);break;
      case 'Roll In': rotation=-math.pi*2*(1-eased);scale=.5+.5*eased;animated=Transform.rotate(angle:rotation,child:Transform.scale(scale:scale,child:child));break;
      case 'Roll Out': rotation=math.pi*2*eased;scale=1-.5*eased;animated=Transform.rotate(angle:rotation,child:Transform.scale(scale:scale,child:child));break;
      case 'Expand': scale=.4+.6*eased;animated=Transform.scale(scale:scale,child:child);break;
      case 'Shrink': scale=1-.6*eased;animated=Transform.scale(scale:scale,child:child);break;
      case 'Float Up': shift=Offset(0,-.1*math.sin(t*math.pi));animated=Transform.translate(offset:shift*60,child:child);break;
      case 'Float Down': shift=Offset(0,.1*math.sin(t*math.pi));animated=Transform.translate(offset:shift*60,child:child);break;
      case 'Zoom Pulse': scale=1+.1*math.sin(t*math.pi*2);animated=Transform.scale(scale:scale,child:child);break;
      case 'Spin Loop': rotation=math.pi*2*t;animated=Transform.rotate(angle:rotation,child:child);break;
      case 'Crossfade': opacity=t;break;
    }
    return Opacity(opacity:opacity.clamp(0.0,1.0).toDouble(),child:animated);
  });
}

class _LinesPainter extends CustomPainter { @override void paint(Canvas c,Size s){final p=Paint()..color=Colors.black.withOpacity(.13);for(double y=0;y<s.height;y+=4)c.drawRect(Rect.fromLTWH(0,y,s.width,1),p);} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _PixelPainter extends CustomPainter { @override void paint(Canvas c,Size s){final p=Paint()..color=Colors.white.withOpacity(.04);for(double y=0;y<s.height;y+=8)for(double x=0;x<s.width;x+=8)c.drawRect(Rect.fromLTWH(x,y,4,4),p);} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _SpecklePainter extends CustomPainter { _SpecklePainter({this.dust=false}); final bool dust; @override void paint(Canvas c,Size s){final p=Paint()..color=Colors.white.withOpacity(dust ? 0.55 : 0.09);for(int i=0;i<140;i++){final x=(i*73%997)/997*s.width,y=(i*137%991)/991*s.height;c.drawCircle(Offset(x,y),dust ? (i%3+1).toDouble():1,p);}} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _BokehPainter extends CustomPainter { @override void paint(Canvas c,Size s){for(int i=0;i<18;i++){final p=Paint()..color=Colors.white.withOpacity(.13)..style=PaintingStyle.stroke..strokeWidth=2;c.drawCircle(Offset((i*83%997)/997*s.width,(i*119%991)/991*s.height),4+(i*7%18).toDouble(),p);}} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _HalftonePainter extends CustomPainter { @override void paint(Canvas c,Size s){final p=Paint()..color=Colors.black.withOpacity(.09);for(double y=0;y<s.height;y+=6)for(double x=0;x<s.width;x+=6)c.drawCircle(Offset(x,y),1.1,p);} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _GlitchPainter extends CustomPainter { @override void paint(Canvas c,Size s){final p=Paint()..color=Colors.red.withOpacity(.16);for(int i=0;i<5;i++)c.drawRect(Rect.fromLTWH((i*71%100)/100*s.width,(i*37%100)/100*s.height,s.width*.22,3),p);p.color=Colors.cyan.withOpacity(.13);for(int i=0;i<5;i++)c.drawRect(Rect.fromLTWH((i*47%100)/100*s.width,(i*53%100)/100*s.height,s.width*.16,2),p);} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
class _RipplePainter extends CustomPainter { @override void paint(Canvas c,Size s){for(int i=0;i<5;i++){final p=Paint()..color=Colors.white.withOpacity(.07)..style=PaintingStyle.stroke;c.drawCircle(Offset(s.width*.5,s.height*.5),8+i*10,p);}} @override bool shouldRepaint(covariant CustomPainter oldDelegate)=>false; }
