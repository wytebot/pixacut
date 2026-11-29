import 'package:shared_preferences/shared_preferences.dart';
import 'pixcut_api.dart';
import 'package:uuid/uuid.dart';

class ProFeatureCatalog {
  static const filters = <String>[
    'Warm Cinema','Cool Cinema','Golden Hour','Soft Pastel','Vintage Film','Mono Noir','High Contrast','Matte Fade','Clean Studio','Dream Glow',
    'Sunset Boost','Ocean Blue','Forest Green','Rose Tint','Amber Grain','Silver Screen','Night Neon','Lush Portrait','Muted Earth','Crisp Detail',
    'Retro 90s','Polaroid','Cloud Soft','Moody Slate','Bright Pop',
    'Arctic Glass','Cobalt Night','Peach Skin','Sage Calm','Lavender Haze','Desert Dust','Tokyo Neon','Bleach Bypass','Copper Tone','Blue Hour',
    'Soft Focus','Rich Shadow','Editorial','Creamy Highlights','Teal & Orange','Faded Memories','Candy Color','Film Negative','Autumn Leaves','Spring Bloom',
    'Deep Ocean','Rainy Day','Candlelight','Minimal Gray','Rose Gold',
  ];
  static const animations = <String>[
    'Fade In','Fade Out','Zoom In','Zoom Out','Slide Left','Slide Right','Slide Up','Slide Down','Pop','Bounce',
    'Rotate In','Rotate Out','Blur In','Blur Out','Pulse','Shake','Wipe Left','Wipe Right','Wipe Up','Wipe Down',
    'Swing','Flip X','Flip Y','Drift','Spring Reveal',
    'Reveal Circle','Reveal Vertical','Reveal Horizontal','Drop In','Rise In','Fall Out','Swoop Left','Swoop Right','Elastic','Heartbeat',
    'Flash','Flicker','Jelly','Tada','Rubber Band','Tilt In','Tilt Out','Roll In','Roll Out','Expand','Shrink',
    'Float Up','Float Down','Zoom Pulse','Spin Loop',
  ];
  static const effects = <String>[
    'Glow','Soft Blur','Motion Blur','Film Grain','Light Leak','Vignette','Chromatic Shift','Lens Flare','Pixelate','Scan Lines',
    'Glitch','Ripple','Wave Warp','Radial Blur','Sharpen','Dust','Bokeh','Edge Sketch','Prism','Color Splash',
    'Shadow Depth','Glow Trails','Frosted Glass','Miniature','Halftone',
    'Posterize','Solarize','Emboss','Invert','Thermal Map','Night Vision','Noise','Double Exposure','Mirror','Kaleidoscope',
    'Swirl','Liquify Preview','Dream Blur','Bloom','Lens Distortion','Fish Eye','Tunnel','Water Reflection','Paper Texture','Old TV',
    'VHS','3D Anaglyph','Soft Focus','Color Bleed','Comic',
  ];
  static const freeCount = 25;
  static const freeSuccessfulUses = 20;
  static List<String> listFor(String category) => switch (category) {
    'Filters' => filters, 'Animations' => animations, 'Effects' => effects, _ => const [],
  };
  static bool isFree(String category, String name) {
    final list=listFor(category);
    final index=list.indexOf(name);
    return index>=0 && index<freeCount;
  }
  static int freeCountFor(String category) => listFor(category).take(freeCount).length;
  static int proCountFor(String category) => listFor(category).length-freeCountFor(category);
}



/// Server-backed trials when the PIXCUT API is configured; local fallback is
/// deliberately not accepted as an export entitlement by the server.
class ProUsageStore {
  String? lastGrant;String? lastOperationId;
  static const _prefix = 'pixcut_trial_usage_v1_';
  Future<int> usage(String featureKey) async {
    try {final status=await PixcutApi.entitlement();final usage=status['usage'];if(usage is Map)return (usage[featureKey] as num?)?.toInt()??0;}catch(_){}
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_prefix$featureKey') ?? 0;
  }
  Future<bool> consumeSuccessfulUse(String featureKey, {required bool pro,required String projectId}) async {
    lastGrant=null;lastOperationId=const Uuid().v4();
    if (pro) return true;
    try {
      final server=await PixcutApi.consumeTrial(featureKey,projectId,lastOperationId!);
      lastGrant=server['grant'] as String?;
      return server['pro']==true || (server['trialAvailable']==true && lastGrant!=null);
    } catch (_) {
      // Fail closed for server entitlement; allow the editing action but mark
      // it non-exportable unless a server-signed trial grant is obtained.
      return false;
    }
  }
}
