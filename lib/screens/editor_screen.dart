import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import '../services/record_platform.dart';
import '../models/project.dart';
import '../services/media_ref.dart';
import '../services/media_store.dart';
import '../services/media_platform.dart';
import '../services/pro_feature_catalog.dart';
import '../services/font_catalog.dart';
import '../services/creative_preview.dart';
import 'menu_screen.dart';
import 'sound_library_sheet.dart';
import 'ai_editor_assistant.dart';
import '../services/pixcut_api.dart';
import '../services/media_bytes.dart';
import '../services/revoke_media.dart';
import '../services/sticker_catalog.dart';
import '../services/capacitor_bridge.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.project, required this.onChanged});
  final PixcutProject project;
  final Future<void> Function(PixcutProject) onChanged;
  @override State<EditorScreen> createState() => _EditorScreenState();
}
class _EditorScreenState extends State<EditorScreen> with TickerProviderStateMixin {
  String _selected = 'none';
  String? _selectedMediaRef, _selectedAudioRef;
  String _activeTool = 'Media';
  VideoPlayerController? _video;
  final Map<String, VideoPlayerController> _overlayVideoControllers = {};
  String? _activeVideoRef;
  double _overlayScale = 1, _scaleAtGestureStart = 1, _previewZoom = 1, _previewZoomStart = 1, _stickerScaleAtGestureStart=1; String? _activeStickerOperationId;
  Offset _overlayOffset = Offset.zero;
  String _overlayText = 'Your text';
  String _fontFamily='Roboto';
  FontWeight _fontWeight=FontWeight.bold;
  FontStyle _fontStyle=FontStyle.normal;
  Color _textColor=Colors.white;
  Color? _strokeColor;
  double _strokeWidth=1.5;
  bool _textShadow=true;
  bool _playing = false;
  bool _autosave = true, _dirty = false;
  double _speed = 1, _volume = 1, _opacity = 1, _mediaOpacity=1, _textOpacity=1;
  double _trimStart = 0, _trimEnd = 1, _audioTrimStart=0, _audioTrimEnd=1;
  double _brightness=0, _contrast=1, _saturation=1;
  String _cropRatio = 'Free';
  String? _appliedFilter, _appliedEffect, _appliedAnimation;
  final ProUsageStore _usage = ProUsageStore();
  late final AnimationController _animController;
  final List<String> _toolItems = ['Media','Camera','Audio','Voiceover recording','Text','Overlay','Stickers','Effects','Filters','Canvas','Adjust','Export settings','More'];
  @override void initState() { super.initState(); _animController=AnimationController(vsync:this,duration:const Duration(milliseconds:1200)); _loadAutosavePreference(); _selectedMediaRef=widget.project.mediaPaths.lastOrNull; if(_selectedMediaRef!=null)_selected=MediaRef.video(_selectedMediaRef!)?'video':MediaRef.image(_selectedMediaRef!)?'image':'none'; _rebuildProFlags(); if(widget.project.editOperations.any((op)=>op['kind']=='text'))_selected='text'; _initializeLatestVideo(); }
  Future<void> _initializeLatestVideo() async {
    final selectedRef=_selectedMediaRef;
    if(selectedRef!=null&&MediaRef.video(selectedRef))await _loadVideoRef(selectedRef);
  }
  Future<void> _loadVideoRef(String ref) async {
    if(_activeVideoRef==ref&&_video!=null)return;
    final previousRef=_activeVideoRef;
    _playing=false;await _video?.dispose();_video=null;
    if(previousRef!=null&&previousRef!=ref)releaseVideoRef(previousRef);
    _activeVideoRef=ref;
    final c=videoController(ref);
    try { await c.initialize(); if(!mounted){c.dispose();return;} await c.setPlaybackSpeed(_speed);await c.setVolume(_volume);c.addListener((){if(mounted)setState((){});});setState(()=>_video=c); }
    catch(_){c.dispose();releaseVideoRef(ref);if(_activeVideoRef==ref)_activeVideoRef=null;if(mounted)_toast('This video format is not supported for preview on this platform.');}
  }
  Future<void> _importMedia({bool audio = false}) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: audio ? FileType.audio : FileType.media, allowMultiple: !audio, withData: kIsWeb);
      if (result == null || result.files.isEmpty) return;
      final refs = <String>[]; final audioNames=<String,String>{};
      for (final f in result.files) {
        if (f.size > 250 * 1024 * 1024) { _toast('${f.name} is larger than the 250 MB import safety limit.'); continue; }
        if (!kIsWeb && f.path != null && f.path!.isNotEmpty) { refs.add(f.path!); audioNames[f.path!]=f.name; continue; }
        final bytes = f.bytes;
        if (bytes == null) continue;
        final stored=await MediaStore.save(bytes, mime: MediaRef.mime(f.name)); refs.add(stored);audioNames[stored]=f.name;
      }
      if (refs.isEmpty) { _toast('The browser or file provider did not return readable media.'); return; }
      setState(() {
        if (audio) { _selected = 'audio'; _video?.pause(); _playing=false; }
        else { widget.project.mediaPaths.addAll(refs); _selectedMediaRef=refs.last; _selected=MediaRef.video(refs.last)?'video':MediaRef.image(refs.last)?'image':'none'; if(_selected=='image'){_video?.pause();_playing=false;} }
      });
      if(audio){for(final ref in refs){final trial=await _usage.consumeSuccessfulUse('audio',pro:false,projectId:widget.project.id);widget.project.audioPaths.add(ref);_recordOperation('audioImport',{'ref':ref,'name':audioNames[ref]??'Audio track','trialAvailable':trial,'trialGrant':_usage.lastGrant,'trialOperationId':_usage.lastOperationId});}}else{await _commitProject();}
      if (!audio && MediaRef.video(refs.last)) await _loadVideoRef(refs.last);
      _toast('${refs.length} ${audio ? 'audio' : 'media'} item${refs.length == 1 ? '' : 's'} added');
    } catch (_) { _toast('Import failed. Please try a smaller file or another provider.'); }
  }
  Future<void> _showAudioLibrary() async { final api=await PixcutApi.base(); if(!mounted)return; await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SizedBox(height:MediaQuery.sizeOf(ctx).height*.82,child:SoundLibrarySheet(apiBase:api,onAdd:(ref,title)async{final allowed=await _usage.consumeSuccessfulUse('audio',pro:false,projectId:widget.project.id);widget.project.audioPaths.add(ref);_recordOperation('audioImport',{'ref':ref,'name':title,'trialAvailable':allowed,'trialGrant':_usage.lastGrant,'trialOperationId':_usage.lastOperationId});_toast(allowed?'Sound added to timeline.':'Sound added; export requires Pro.');}))); }
  Future<void> _loadAutosavePreference() async { final prefs=await SharedPreferences.getInstance(); if(mounted)setState(()=>_autosave=prefs.getBool('pixcut_autosave')??true); }
  Future<void> _commitProject() async { if(_autosave){await widget.onChanged(widget.project);if(mounted)setState(()=>_dirty=false);}else if(mounted)setState(()=>_dirty=true); }
  Future<void> _saveProjectNow() async { await widget.onChanged(widget.project);if(mounted)setState(()=>_dirty=false); }
  void _toast(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  @override void dispose() { _video?.dispose(); for(final entry in _overlayVideoControllers.entries){entry.value.dispose();releaseVideoRef(entry.key);} if(_activeVideoRef!=null)releaseVideoRef(_activeVideoRef!); _animController.dispose(); super.dispose(); }
  List<String> get _contextTools {
    switch (_selected) {
      case 'video': return ['Trim','Split','Speed','Volume','Animation','Adjust','Filters','Effects','Overlay','Stickers','Crop','More'];
      case 'audio': return ['Trim','Volume','Fade','Equalizer','Denoise','Extract','Audio library','More'];
      case 'text': return ['Edit','Font','Style','Color','Stroke','Shadow','Position','Opacity','More'];
      case 'image': return ['Crop','Adjust','Filters','Effects','Overlay','Stickers','Opacity','Animation','Replace','More'];
      default: return _toolItems;
    }
  }
  void _toolTap(String tool) {
    setState(() => _activeTool = tool);
    switch (tool) {
      case 'Media': _importMedia(); break;
      case 'Audio': _showAudioLibrary(); break;
      case 'Overlay': _pickImageOverlay(); break;
      case 'Text': _addText(); break;
      case 'Stickers': _stickerPicker(); break;
      case 'Canvas': _canvasColorDialog(); break;
      case 'More': _showMoreTools(); break;
      case 'Filters': _showFeaturePicker('Filters'); break;
      case 'Effects': _showFeaturePicker('Effects'); break;
      case 'Animation': _showFeaturePicker('Animations'); break;
      case 'Trim': _trimDialog(); break;
      case 'Split': _splitAtPlayhead(); break;
      case 'Speed': _speedDialog(); break;
      case 'Volume': _volumeDialog(); break;
      case 'Adjust': _adjustDialog(); break;
      case 'Crop': _cropDialog(); break;
      case 'Opacity': _opacityDialog(); break;
      case 'Edit': _addText(edit: true); break;
      case 'Font': _fontPicker(); break;
      case 'Style': _textStyleDialog(); break;
      case 'Color': _textColorPicker(); break;
      case 'Stroke': _textStrokeDialog(); break;
      case 'Shadow': _textShadowDialog(); break;
      case 'Position': _textPositionDialog(); break;
      case 'Replace': _replaceSelected(); break;
      case 'Extract': _extractAudio(); break;
      case 'Fade': _audioFadeDialog(); break;
      case 'Equalizer': _equalizerDialog(); break;
      case 'Denoise': _denoiseDialog(); break;
      case 'Audio library': _showAudioLibrary(); break;
      case 'Camera': _captureCamera(); break;
      case 'Voiceover recording': _recordVoiceover(); break;
      case 'Undo': _undo(); break;
      case 'Redo': _redo(); break;
      case 'Export settings': Navigator.push(context,MaterialPageRoute(builder:(_)=>const ExportSettingsPage())); break;
      case 'Aspect ratio': _cropDialog(); break;
      case 'Rotate': _rotateDialog(); break;
      case 'Flip': _flipDialog(); break;
      case 'Canvas color': _canvasColorDialog(); break;
      case 'Compression': Navigator.push(context,MaterialPageRoute(builder:(_)=>const ExportSettingsPage())); break;
      default: _toolConfigurationDialog(tool);
    }
  }
  Future<void> _addText({bool edit = false}) async {
    final c = TextEditingController(text: edit ? _overlayText : 'Your text');
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: Text(edit ? 'Edit text overlay' : 'Add text overlay'), content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Type text')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Apply'))]));
    if (value != null && value.isNotEmpty) { setState(() { _selected = 'text'; _overlayText = value; _overlayScale = 1; _overlayOffset = Offset.zero; }); _recordOperation('text', {'text':value}); }
  }
  Future<void> _pickImageOverlay() async {
    try {
      final result=await FilePicker.platform.pickFiles(type:FileType.media,allowMultiple:false,withData:kIsWeb);
      if(result==null||result.files.isEmpty)return;
      final f=result.files.first;
      if(f.size>150*1024*1024){_toast('Overlay media exceeds 150 MB.');return;}
      if(!MediaRef.image(f.name)&&!MediaRef.video(f.name)){_toast('Choose an image or video for the overlay.');return;}
      String? ref;
      if(!kIsWeb&&f.path!=null&&f.path!.isNotEmpty)ref=f.path;
      else if(f.bytes!=null)ref=await MediaStore.save(f.bytes!,mime:MediaRef.mime(f.name));
      if(ref==null){_toast('Unable to read the selected image.');return;}
      _recordOperation('imageOverlay',{'ref':ref,'name':f.name,'type':MediaRef.video(ref)?'video':'image','x':0.0,'y':0.0,'scale':1.0,'opacity':1.0});
      if(MediaRef.video(ref))await _loadOverlayVideo(ref);
      setState(()=>_selected='overlay');
      _toast('Overlay added. Drag or pinch it in preview, or use Move controls.');
    }catch(_){_toast('Could not import overlay image.');}
  }
  Future<void> _loadOverlayVideo(String ref) async {
    if(_overlayVideoControllers.containsKey(ref))return;
    final c=videoController(ref);
    try { await c.initialize(); await c.setLooping(true); await c.setVolume(0); if(!mounted){c.dispose();return;} setState(()=>_overlayVideoControllers[ref]=c); await c.play(); }
    catch(_){c.dispose();_toast('Overlay video preview unavailable for this format.');}
  }
  Future<void> _overlayControls(Map<String,dynamic> operation) async {
    final d=Map<String,dynamic>.from(operation['data'] as Map? ?? const{});
    double scale=(d['scale'] as num?)?.toDouble()??1, opacity=(d['opacity'] as num?)?.toDouble()??1;
    final ok=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Overlay controls',style:Theme.of(ctx).textTheme.titleLarge),const SizedBox(height:8),Text('Size ${scale.toStringAsFixed(1)}×'),Slider(value:scale,min:.2,max:5,onChanged:(v)=>refresh(()=>scale=v)),Text('Opacity ${(opacity*100).round()}%'),Slider(value:opacity,min:0,max:1,onChanged:(v)=>refresh(()=>opacity=v)),Row(children:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),const Spacer(),FilledButton.icon(onPressed:()=>Navigator.pop(ctx,true),icon:const Icon(Icons.open_with),label:const Text('Move in preview'))])]))));
    if(ok!=true)return;d['scale']=scale;d['opacity']=opacity;operation['data']=d;setState(()=>_selected='overlay');await _commitProject();
  }
  Future<void> _adjustCatalogItem(String category,String name,bool free) async {
    double strength=1,opacity=1,duration=1.0,scale=1;
    final applied=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>SafeArea(child:Padding(padding:EdgeInsets.fromLTRB(20,10,20,MediaQuery.of(ctx).viewInsets.bottom+18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text('$name controls',style:Theme.of(ctx).textTheme.titleLarge),const SizedBox(height:8),if(category=='Filters'||category=='Effects')Text('Strength ${(strength*100).round()}%'),if(category=='Filters'||category=='Effects')Slider(value:strength,min:0,max:1,onChanged:(v)=>refresh(()=>strength=v)),Text('Opacity ${(opacity*100).round()}%'),Slider(value:opacity,min:0,max:1,onChanged:(v)=>refresh(()=>opacity=v)),if(category=='Animations')Text('Duration / speed ${(duration).toStringAsFixed(1)} s'),if(category=='Animations')Slider(value:duration,min:.2,max:10,onChanged:(v)=>refresh(()=>duration=v)),Row(children:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),const Spacer(),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])])))));
    if(applied!=true)return;
    final trial=free?true:await _usage.consumeSuccessfulUse(category.toLowerCase(),pro:false,projectId:widget.project.id);
    _recordOperation(category.toLowerCase(),{'name':name,'strength':strength,'opacity':opacity,'scale':scale,'duration':duration,'trialAvailable':trial,'trialGrant':free?null:_usage.lastGrant,'trialOperationId':free?null:_usage.lastOperationId,'tier':free?'free':'pro'});
    if(category=='Filters')_appliedFilter=name;if(category=='Effects')_appliedEffect=name;if(category=='Animations'){_appliedAnimation=name;_animController.duration=Duration(milliseconds:(duration*1000).round());_animController.repeat(reverse:true);}
    setState(()=>_activeTool=category);
    _toast('$name applied with adjustments.');
  }
  Future<void> _stickerPicker() async {
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SafeArea(child:SizedBox(height:MediaQuery.of(ctx).size.height*.72,child:Column(children:[
      const Padding(padding:EdgeInsets.all(12),child:Text('Live stickers · 50 built-in',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800))),
      const Padding(padding:EdgeInsets.symmetric(horizontal:14),child:Text('Tap to add. Stickers are local, animated previews and export as text-glyph overlays where supported.',textAlign:TextAlign.center)),
      Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:5,childAspectRatio:.82,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:pixcutStickers.length,itemBuilder:(ctx,i){final sticker=pixcutStickers[i];return InkWell(borderRadius:BorderRadius.circular(12),onTap:()async{Navigator.pop(ctx);await _adjustSticker(sticker);},child:Stack(children:[Container(decoration:BoxDecoration(color:Theme.of(ctx).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(12)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(sticker.glyph,style:const TextStyle(fontSize:28)),const SizedBox(height:4),Text(sticker.name,style:const TextStyle(fontSize:10),maxLines:1,overflow:TextOverflow.ellipsis),if(sticker.pro)const Text('PRO',style:TextStyle(fontSize:9,color:Colors.orange,fontWeight:FontWeight.bold))]),),Positioned(right:0,top:0,child:IconButton(icon:const Icon(Icons.tune,size:15),tooltip:'Adjust sticker',onPressed:(){Navigator.pop(ctx);_adjustSticker(sticker);} ))]));})),
    ]))));
  }
  Future<void> _adjustSticker(PixcutSticker sticker) async {
    double scale=1,opacity=1,duration=1;
    final applied=await showModalBottomSheet<bool>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,children:[Text('${sticker.name} settings',style:Theme.of(ctx).textTheme.titleLarge),Text('Size ${scale.toStringAsFixed(1)}×'),Slider(value:scale,min:.3,max:4,onChanged:(v)=>refresh(()=>scale=v)),Text('Opacity ${(opacity*100).round()}%'),Slider(value:opacity,min:0,max:1,onChanged:(v)=>refresh(()=>opacity=v)),Text('Motion speed ${duration.toStringAsFixed(1)} s'),Slider(value:duration,min:.2,max:10,onChanged:(v)=>refresh(()=>duration=v)),Row(children:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),const Spacer(),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply sticker'))])]))));
    if(applied!=true)return;capacitorHapticLight();final available=sticker.pro?await _usage.consumeSuccessfulUse('stickers',pro:false,projectId:widget.project.id):true;
    _recordOperation('sticker',{'name':sticker.name,'glyph':sticker.glyph,'motion':sticker.motion,'x':0,'y':0,'scale':scale,'opacity':opacity,'duration':duration,'tier':sticker.pro?'pro':'free','trialAvailable':available,'trialGrant':sticker.pro?_usage.lastGrant:null,'trialOperationId':sticker.pro?_usage.lastOperationId:null});
    _animController.duration=Duration(milliseconds:(duration*1000).round());_animController.repeat(reverse:true);setState(()=>_selected='sticker');_toast(sticker.pro?(available?'${sticker.name} added; trial counted.':'${sticker.name} added; export requires Pro.'):'${sticker.name} sticker added free');
  }
  List<Map<String,dynamic>> get _stickerOperations => widget.project.editOperations.where((op)=>op['kind']=='sticker').toList();
  void _recordOperation(String kind, Map<String, dynamic> data) {
    widget.project.editOperations.add({'kind':kind,'data':data,'at':DateTime.now().toIso8601String()});
    widget.project.redoOperations.clear(); _rebuildProFlags(); _commitProject();
  }
  void _rebuildProFlags() {
    final applied=<String>[], blocked=<String>[];
    _trimStart=0;_trimEnd=1;_speed=1;_volume=1;_opacity=1;_mediaOpacity=1;_textOpacity=1;_brightness=0;_contrast=1;_saturation=1;_overlayText='Your text';_overlayScale=1;_overlayOffset=Offset.zero;_cropRatio='Free';
    String? filter,effect,animation;
    for(final op in widget.project.editOperations){final kind=op['kind']?.toString()??'';final data=Map<String,dynamic>.from(op['data'] as Map? ?? const {});final name=data['name']?.toString();
      if(kind=='trim'){_trimStart=(data['start'] as num?)?.toDouble()??_trimStart;_trimEnd=(data['end'] as num?)?.toDouble()??_trimEnd;}
      if(kind=='audioTrim'){_audioTrimStart=(data['start'] as num?)?.toDouble()??_audioTrimStart;_audioTrimEnd=(data['end'] as num?)?.toDouble()??_audioTrimEnd;}
      if(kind=='speed')_speed=(data['value'] as num?)?.toDouble()??_speed;
      if(kind=='volume')_volume=(data['value'] as num?)?.toDouble()??_volume;
      if(kind=='opacity'){_opacity=(data['value'] as num?)?.toDouble()??_opacity;if(data['target']=='text')_textOpacity=_opacity;else _mediaOpacity=_opacity;}
      if(kind=='adjust'){_brightness=(data['brightness'] as num?)?.toDouble()??_brightness;_contrast=(data['contrast'] as num?)?.toDouble()??_contrast;_saturation=(data['saturation'] as num?)?.toDouble()??_saturation;}
      if(kind=='text'&&data['text'] is String)_overlayText=data['text'] as String;
      if(kind=='font'&&data['family'] is String)_fontFamily=data['family'] as String;
      if(kind=='textStyle'){_fontWeight=data['bold']==true?FontWeight.bold:FontWeight.normal;_fontStyle=data['italic']==true?FontStyle.italic:FontStyle.normal;}
      if(kind=='textColor'&&data['color'] is int)_textColor=Color(data['color'] as int);
      if(kind=='textStroke'){_strokeColor=data['color'] is int?Color(data['color'] as int):null;_strokeWidth=(data['width'] as num?)?.toDouble()??_strokeWidth;}
      if(kind=='textShadow'&&data['enabled'] is bool)_textShadow=data['enabled'] as bool;
      if(kind=='textPosition'){_overlayOffset=Offset((data['x'] as num?)?.toDouble()??_overlayOffset.dx,(data['y'] as num?)?.toDouble()??_overlayOffset.dy);}
      if(kind=='textTransform'){_overlayScale=(data['scale'] as num?)?.toDouble()??_overlayScale;_overlayOffset=Offset((data['x'] as num?)?.toDouble()??_overlayOffset.dx,(data['y'] as num?)?.toDouble()??_overlayOffset.dy);}
      if(kind=='cropRatio'&&data['ratio'] is String)_cropRatio=data['ratio'] as String;
      if((kind=='audioImport'||kind=='audioVoiceover'||kind=='audioExtract')&&data['ref'] is String){final label=kind=='audioVoiceover'?'Voiceover recording':data['name']?.toString()??'Audio track';final feature='Audio: $label';if(!applied.contains(feature))applied.add(feature);if(data['trialAvailable']==false&&!blocked.contains(feature))blocked.add(feature);}
      if(kind=='filters'&&name!=null){filter=name;final feature='Filters: $name';if(!applied.contains(feature))applied.add(feature);if(data['trialAvailable']==false&&!blocked.contains(feature))blocked.add(feature);}
      if(kind=='effects'&&name!=null){effect=name;final feature='Effects: $name';if(!applied.contains(feature))applied.add(feature);if(data['trialAvailable']==false&&!blocked.contains(feature))blocked.add(feature);}
      if(kind=='animations'&&name!=null){animation=name;final feature='Animations: $name';if(!applied.contains(feature))applied.add(feature);if(data['trialAvailable']==false&&!blocked.contains(feature))blocked.add(feature);}
      if(kind=='sticker'&&name!=null&&data['tier']=='pro'){final feature='Stickers: $name';if(!applied.contains(feature))applied.add(feature);if(data['trialAvailable']==false&&!blocked.contains(feature))blocked.add(feature);}
    }
    widget.project.appliedProFeatures=applied;widget.project.exportBlockedFeatures=blocked;_appliedFilter=filter;_appliedEffect=effect;_appliedAnimation=animation;if(animation!=null||widget.project.editOperations.any((op)=>op['kind']=='sticker')){if(!_animController.isAnimating)_animController.repeat(reverse:true);}else{_animController.stop();_animController.value=0;}
  }
  Future<void> _undo() async { if(widget.project.editOperations.isEmpty){_toast('Nothing to undo.');return;} final undone=widget.project.editOperations.removeLast();widget.project.redoOperations.add(undone);final d=Map<String,dynamic>.from(undone['data'] as Map? ?? const {});if(undone['kind']=='audioImport'||undone['kind']=='audioVoiceover'||undone['kind']=='audioExtract')widget.project.audioPaths.remove(d['ref']);setState(_rebuildProFlags);await _video?.setPlaybackSpeed(_speed);await _video?.setVolume(_volume);await _commitProject(); }
  Future<void> _redo() async { if(widget.project.redoOperations.isEmpty){_toast('Nothing to redo.');return;}final redone=widget.project.redoOperations.removeLast();widget.project.editOperations.add(redone);final d=Map<String,dynamic>.from(redone['data'] as Map? ?? const {});if((redone['kind']=='audioImport'||redone['kind']=='audioVoiceover'||redone['kind']=='audioExtract')&&d['ref'] is String&&!widget.project.audioPaths.contains(d['ref']))widget.project.audioPaths.add(d['ref'] as String);setState(_rebuildProFlags);await _video?.setPlaybackSpeed(_speed);await _video?.setVolume(_volume);await _commitProject(); }

  Future<void> _showMoreTools() async {
    const tools = ['Rotate','Flip','Canvas color','Aspect ratio','Export settings','Voiceover recording','Overlay','Stickers','Filters','Effects','Animation','Adjust','Crop','Opacity','Replace','Undo','Redo'];
    await showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: tools.map((name) => ListTile(title: Text(name), leading: const Icon(Icons.tune), onTap: () { Navigator.pop(ctx); _toolTap(name); })).toList())));
  }
  Future<void> _extractAudio() async {final ref=_selectedMediaRef;if(ref==null||!MediaRef.video(ref)){_toast('Select a video clip first.');return;}final allowed=await _usage.consumeSuccessfulUse('audio',pro:false,projectId:widget.project.id);widget.project.audioPaths.add(ref);_recordOperation('audioExtract',{'ref':ref,'trialAvailable':allowed,'trialGrant':_usage.lastGrant,'trialOperationId':_usage.lastOperationId,'tier':'pro'});_toast(allowed?'Audio extracted as a track (trial use counted).':'Audio extraction added. Export requires Pro.');}
  Future<void> _audioFadeDialog() async {String type='in';double duration=1;final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Audio fade'),content:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<String>(value:type,items:const[DropdownMenuItem(value:'in',child:Text('Fade in')),DropdownMenuItem(value:'out',child:Text('Fade out'))],onChanged:(v)=>refresh(()=>type=v??type)),Text('${duration.toStringAsFixed(1)} seconds'),Slider(min:.1,max:5,value:duration,onChanged:(v)=>refresh(()=>duration=v))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));if(ok==true)_recordOperation('fade',{'type':type,'duration':duration});}
  Future<void> _equalizerDialog() async {double low=0,high=0;final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Audio equalizer'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('Bass ${low.toStringAsFixed(1)} dB'),Slider(min:-12,max:12,value:low,onChanged:(v)=>refresh(()=>low=v)),Text('Treble ${high.toStringAsFixed(1)} dB'),Slider(min:-12,max:12,value:high,onChanged:(v)=>refresh(()=>high=v))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));if(ok==true)_recordOperation('equalizer',{'low':low,'high':high});}
  Future<void> _denoiseDialog() async {double level=0;final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Noise reduction'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('Reduction ${level.round()} dB'),Slider(min:0,max:30,value:level,onChanged:(v)=>refresh(()=>level=v))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));if(ok==true)_recordOperation('denoise',{'level':level});}
  Future<void> _rotateDialog() async {int degrees=90;final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Rotate media'),content:DropdownButtonFormField<int>(value:degrees,items:const[DropdownMenuItem(value:90,child:Text('90°')),DropdownMenuItem(value:180,child:Text('180°')),DropdownMenuItem(value:270,child:Text('270°'))],onChanged:(v)=>refresh(()=>degrees=v??90)),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));if(ok==true)_recordOperation('rotate',{'degrees':degrees});}
  Future<void> _flipDialog() async {final axis=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Flip media'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'cancel'),child:const Text('Cancel')),TextButton(onPressed:()=>Navigator.pop(ctx,'horizontal'),child:const Text('Horizontal')),FilledButton(onPressed:()=>Navigator.pop(ctx,'vertical'),child:const Text('Vertical'))]));if(axis!=null&&axis!='cancel')_recordOperation('flip',{'axis':axis});}
  Future<void> _canvasColorDialog() async {final c=await _chooseColor('Canvas background color',Colors.black);if(c!=null)_recordOperation('canvasColor',{'color':c.value});}
  Future<void> _toolConfigurationDialog(String tool) async {const unsupported={'Chroma key','Masking','Keyframes','Picture-in-picture','Speed curve','Color curves','HSL','LUTs','Stabilization','Scene detection','Background remove','Auto captions','Rotate','Flip','Canvas color','Compression','Project settings','Overlay'};final message=unsupported.contains(tool)?'$tool is not implemented in the current renderer yet. This action will not be added as a fake edit.':'$tool is available through the relevant editor controls.';await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(tool),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));}

  static const _textPalette=<Color>[Colors.white,Colors.black,Colors.red,Colors.orange,Colors.amber,Colors.yellow,Colors.green,Colors.teal,Colors.cyan,Colors.blue,Colors.indigo,Colors.purple,Colors.pink,Colors.brown,Colors.grey];
  Future<void> _fontPicker() async { await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SizedBox(height:MediaQuery.of(ctx).size.height*.72,child:ListView(children:PixcutFontCatalog.fonts.map((family)=>ListTile(title:Text(family,style:TextStyle(fontFamily:family,fontSize:20)),subtitle:Text('Preview — $family'),trailing:_fontFamily==family?const Icon(Icons.check):null,onTap:(){setState(()=>_fontFamily=family);_recordOperation('font',{'family':family});Navigator.pop(ctx);})).toList()))); }
  Future<void> _textStyleDialog() async { bool bold=_fontWeight==FontWeight.bold,italic=_fontStyle==FontStyle.italic;final applied=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Text style'),content:Column(mainAxisSize:MainAxisSize.min,children:[CheckboxListTile(value:bold,onChanged:(v)=>refresh(()=>bold=v??false),title:const Text('Bold')),CheckboxListTile(value:italic,onChanged:(v)=>refresh(()=>italic=v??false),title:const Text('Italic'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])));if(applied!=true)return;setState((){_fontWeight=bold?FontWeight.bold:FontWeight.normal;_fontStyle=italic?FontStyle.italic:FontStyle.normal;});_recordOperation('textStyle',{'bold':bold,'italic':italic});}
  Future<void> _textColorPicker() async { final color=await _chooseColor('Text color',_textColor);if(color==null)return;setState(()=>_textColor=color);_recordOperation('textColor',{'color':color.value}); }
  Future<Color?> _chooseColor(String title,Color selected) async { return showModalBottomSheet<Color>(context:context,showDragHandle:true,builder:(ctx)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(title,style:Theme.of(ctx).textTheme.titleMedium),const SizedBox(height:12),Wrap(spacing:12,runSpacing:12,children:_textPalette.map((c)=>InkWell(onTap:()=>Navigator.pop(ctx,c),child:Container(width:44,height:44,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:selected==c?Theme.of(ctx).colorScheme.primary:Colors.grey,width:selected==c?3:1))))).toList())]))); }
  Future<void> _textStrokeDialog() async { Color color=_strokeColor??Colors.black;double width=_strokeWidth;final action=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Text stroke'),content:Column(mainAxisSize:MainAxisSize.min,children:[Wrap(spacing:8,children:_textPalette.map((c)=>InkWell(onTap:()=>refresh(()=>color=c),child:Container(width:26,height:26,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:color==c?Colors.blue:Colors.grey,width:color==c?3:1))))).toList()),const SizedBox(height:12),Text('Width ${width.toStringAsFixed(1)}'),Slider(min:0,max:5,value:width,onChanged:(v)=>refresh(()=>width=v))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'cancel'),child:const Text('Cancel')),TextButton(onPressed:()=>Navigator.pop(ctx,'remove'),child:const Text('Remove stroke')),FilledButton(onPressed:()=>Navigator.pop(ctx,'apply'),child:const Text('Apply'))])));if(action=='cancel'||action==null)return;if(action=='remove'){setState(()=>_strokeColor=null);_recordOperation('textStroke',{'color':null,'width':0});return;}setState(()=>_strokeColor=width==0?null:color);_strokeWidth=width;_recordOperation('textStroke',{'color':_strokeColor?.value,'width':width}); }
  Future<void> _textShadowDialog() async {final enabled=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Text shadow'),content:SwitchListTile(value:_textShadow,onChanged:(v)=>Navigator.pop(ctx,v),title:const Text('Enable shadow')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,_textShadow),child:const Text('Close'))]));if(enabled==null)return;setState(()=>_textShadow=enabled);_recordOperation('textShadow',{'enabled':enabled});}
  Future<void> _textPositionDialog() async {const step=16.0;await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Text position'),content:Column(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:(){setState(()=>_overlayOffset+=const Offset(0,-step));_recordOperation('textPosition',{'x':_overlayOffset.dx,'y':_overlayOffset.dy});},icon:const Icon(Icons.arrow_upward)),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[IconButton(onPressed:(){setState(()=>_overlayOffset+=const Offset(-step,0));_recordOperation('textPosition',{'x':_overlayOffset.dx,'y':_overlayOffset.dy});},icon:const Icon(Icons.arrow_back)),IconButton(onPressed:(){setState(()=>_overlayOffset=Offset.zero);_recordOperation('textPosition',{'x':0,'y':0});},icon:const Icon(Icons.center_focus_strong)),IconButton(onPressed:(){setState(()=>_overlayOffset+=const Offset(step,0));_recordOperation('textPosition',{'x':_overlayOffset.dx,'y':_overlayOffset.dy});},icon:const Icon(Icons.arrow_forward))]),IconButton(onPressed:(){setState(()=>_overlayOffset+=const Offset(0,step));_recordOperation('textPosition',{'x':_overlayOffset.dx,'y':_overlayOffset.dy});},icon:const Icon(Icons.arrow_downward))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Done'))]));}
  Future<void> _trimDialog() async {
    final isAudio=_selected=='audio'&&_selectedAudioRef!=null;
    final trimRef=isAudio?_selectedAudioRef:_selectedMediaRef;final existingTrim=widget.project.editOperations.where((op)=>op['kind']==(isAudio?'audioTrim':'trim')&&((op['data'] as Map)['ref']==trimRef)).lastOrNull;final trimData=existingTrim==null?const <String,dynamic>{}:Map<String,dynamic>.from(existingTrim['data'] as Map);double a=(trimData['start'] as num?)?.toDouble()??(isAudio?_audioTrimStart:_trimStart), b=(trimData['end'] as num?)?.toDouble()??(isAudio?_audioTrimEnd:_trimEnd);
    final applied=await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(title: Text(isAudio?'Trim audio range':'Trim range'), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('Start ${(a*100).round()}%'), Slider(value:a, min:0,max:(b-.02).clamp(0,1).toDouble(), onChanged:(v)=>update(()=>a=v)), Text('End ${(b*100).round()}%'), Slider(value:b,min:(a+.02).clamp(0,1).toDouble(),max:1,onChanged:(v)=>update(()=>b=v)), const Text('Trim is applied by the export renderer to the selected track.')]), actions: [TextButton(onPressed:()=>Navigator.pop(ctx,false), child:const Text('Cancel')), FilledButton(onPressed:()=>Navigator.pop(ctx,true), child:const Text('Save trim'))])));
    if(applied!=true)return; if(isAudio){setState(() {_audioTrimStart=a;_audioTrimEnd=b;});_recordOperation('audioTrim',{'start':a,'end':b,'ref':_selectedAudioRef});}else{setState(() { _trimStart=a; _trimEnd=b; }); _recordOperation('trim', {'start':a,'end':b,'ref':_selectedMediaRef});}
  }
  void _splitAtPlayhead() { final pos = _video?.value.position.inMilliseconds ?? 0; if(_selectedMediaRef==null||!MediaRef.video(_selectedMediaRef!)){_toast('Select a video clip and place the playhead first.');return;} _recordOperation('split', {'atMs':pos,'ref':_selectedMediaRef}); _toast('Split added at ${pos}ms. Long-press the cut marker to merge/remove it.'); }
  Future<void> _speedDialog() async {
    double value = _speed;
    final applied=await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('Playback speed'), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('${value.toStringAsFixed(2)}×'), Slider(min: .25, max: 3, value: value, onChanged: (v) => update(() => value = v))]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Apply'))],
    )));
    if(applied!=true)return; setState(() => _speed = value); await _video?.setPlaybackSpeed(value); _recordOperation('speed', {'value': value});
  }
  Future<void> _volumeDialog() async {
    double value = _volume;
    final applied=await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('Volume'), content: Column(mainAxisSize: MainAxisSize.min, children: [Text('${(value * 100).round()}%'), Slider(min: 0, max: 2, value: value, onChanged: (v) => update(() => value = v))]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Apply'))],
    )));
    if(applied!=true)return; setState(() => _volume = value); await _video?.setVolume(value); _recordOperation('volume', {'value': value});
  }
  Future<void> _opacityDialog() async {
    double value = _selected=='text'?_textOpacity:_mediaOpacity;
    final applied=await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('Opacity'), content: Slider(min: 0, max: 1, value: value, onChanged: (v) => update(() => value = v)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Apply'))],
    )));
    if(applied!=true)return; setState(() {_opacity=value;if(_selected=='text')_textOpacity=value;else _mediaOpacity=value;}); _recordOperation('opacity', {'value': value,'target':_selected=='text'?'text':'media'});
  }
  Future<void> _adjustDialog() async {
    double brightness = _brightness, contrast = _contrast, saturation = _saturation;
    final applied=await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      title: const Text('Adjust preview'), content: Column(mainAxisSize: MainAxisSize.min, children: [
        _adjustSlider('Brightness', brightness, -1, 1, (v) => update(() => brightness = v)),
        _adjustSlider('Contrast', contrast, 0, 2, (v) => update(() => contrast = v)),
        _adjustSlider('Saturation', saturation, 0, 2, (v) => update(() => saturation = v)),
      ]), actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Apply'))],
    )));
    if(applied!=true)return;setState(()=>_brightness=brightness);_contrast=contrast;_saturation=saturation;_recordOperation('adjust', {'brightness': brightness, 'contrast': contrast, 'saturation': saturation});
  }
  Widget _adjustSlider(String label, double value, double min, double max, ValueChanged<double> change) => Column(children: [Text(label), Slider(min: min, max: max, value: value, onChanged: change)]);
  Future<void> _cropDialog() async { String ratio=_cropRatio; final applied=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Canvas / crop ratio'),content:DropdownButtonFormField<String>(value:ratio,items:['Free','9:16','16:9','1:1','4:5','3:4'].map((e)=>DropdownMenuItem(value:e,child:Text(e))).toList(),onChanged:(v)=>ratio=v??'Free'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Apply'))])); if(applied!=true)return; setState(()=>_cropRatio=ratio);_recordOperation('cropRatio',{'ratio':ratio}); }
  Future<void> _captureCamera() async {
    final mode=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[ListTile(leading:const Icon(Icons.photo_camera),title:const Text('Capture photo'),onTap:()=>Navigator.pop(ctx,'photo')),ListTile(leading:const Icon(Icons.videocam),title:const Text('Record video'),onTap:()=>Navigator.pop(ctx,'video'))])));
    if(mode==null)return;
    try {
      String? ref;
      if(kIsWeb&&mode=='photo'&&await capacitorIsAvailable()){
        final dataUrl=await capacitorCapturePhoto();if(dataUrl==null)return;
        final comma=dataUrl.indexOf(',');if(comma<0)throw Exception('Invalid camera result');
        final bytes=base64Decode(dataUrl.substring(comma+1));ref=await MediaStore.save(bytes,mime:MediaRef.mime('camera.jpg'));
      }else{
        final picker=ImagePicker(); final x=mode=='photo'?await picker.pickImage(source:ImageSource.camera):await picker.pickVideo(source:ImageSource.camera,maxDuration:const Duration(minutes:5)); if(x==null)return;
        ref=kIsWeb?await MediaStore.save(await x.readAsBytes(),mime:MediaRef.mime(x.name)):x.path;
      }
      final mediaRef=ref;if(mediaRef==null)return;
      setState(() { widget.project.mediaPaths.add(mediaRef); _selectedMediaRef=mediaRef; _selected=MediaRef.video(mediaRef)?'video':'image'; }); await _commitProject();
      if(MediaRef.video(mediaRef))await _loadVideoRef(mediaRef);else{await _video?.pause();if(mounted)setState(()=>_playing=false);}
    } catch (_) { _toast('Camera capture is unavailable or permission was denied.'); }
  }
  Future<void> _recordVoiceover() async {
    final recorder=AudioRecorder(); String? output;
    try {
      final allowed=await recorder.hasPermission(); if(!allowed){_toast('Microphone permission is required to record voiceover.');return;}
      output=await voiceoverPath();
      await recorder.start(voiceoverConfig(),path:output);
      if(!mounted){await recorder.dispose();return;}
      final stopped=await showDialog<String>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(title:const Text('Recording voiceover'),content:const Row(children:[Icon(Icons.mic,color:Colors.red),SizedBox(width:12),Expanded(child:Text('Recording. Tap Stop when finished.'))]),actions:[FilledButton.icon(onPressed:()async{final file=await recorder.stop();if(ctx.mounted)Navigator.pop(ctx,file);},icon:const Icon(Icons.stop),label:const Text('Stop'))]));
      if(stopped!=null&&stopped.isNotEmpty){String ref=stopped;if(kIsWeb&&!ref.startsWith('hive:')){final bytes=await readMediaBytes(ref);if(bytes==null||bytes.isEmpty)throw Exception('Web recorder returned no accessible media data');ref=await MediaStore.save(bytes,mime:'audio/webm');revokeMediaBlob(stopped);}final trialAvailable=await _usage.consumeSuccessfulUse('audio',pro:false,projectId:widget.project.id);setState(()=>widget.project.audioPaths.add(ref));_recordOperation('audioVoiceover',{'ref':ref,'trialAvailable':trialAvailable,'trialGrant':_usage.lastGrant,'trialOperationId':_usage.lastOperationId});_toast(trialAvailable?'Voiceover added; free use counted.':'Voiceover added. Export needs Pro.');}
    } catch (_) { _toast('Voice recording could not start on this platform.'); } finally { await recorder.dispose(); }
  }
  Future<void> _replaceSelected() async { _importMedia(); }
  Future<void> _openAI() async { await Navigator.push(context,MaterialPageRoute(builder:(_)=>AiEditorAssistant(onUseInEditor:(text)async{if(!mounted)return;setState((){_selected='text';_overlayText=text;_overlayScale=1;_overlayOffset=Offset.zero;});_recordOperation('text',{'text':text});_toast('AI text added as an editable text layer.');}))); }
  @override Widget build(BuildContext context) {
    return Scaffold(backgroundColor: const Color(0xFF111216), appBar: AppBar(backgroundColor: const Color(0xFF111216), foregroundColor: Colors.white, title: Text(widget.project.title, style: const TextStyle(fontSize: 15)), actions: [IconButton(tooltip:'AI editing assistant',onPressed:_openAI,icon:const Icon(Icons.auto_awesome)), IconButton(onPressed: _undo, icon: const Icon(Icons.undo)), IconButton(onPressed: _redo, icon: const Icon(Icons.redo)), if(_dirty)IconButton(onPressed:_saveProjectNow,tooltip:'Save project',icon:const Icon(Icons.save)), IconButton(onPressed: _attemptExport, tooltip: 'Export', icon: const Icon(Icons.file_upload_outlined))]),
      body: SafeArea(child: Column(children: [
        Expanded(flex: 6, child: GestureDetector(onScaleStart: (_) { _scaleAtGestureStart = _overlayScale; _previewZoomStart = _previewZoom; }, onScaleUpdate: (d) { setState(() { if (_selected == 'text' || _selected == 'overlay') { _overlayScale = (_scaleAtGestureStart * d.scale).clamp(.4, 3.0).toDouble(); _overlayOffset += d.focalPointDelta; } else { _previewZoom = (_previewZoomStart * d.scale).clamp(.65, 3.5).toDouble(); } }); }, onScaleEnd: (_) { if(_selected=='text'||_selected=='overlay')_recordOperation('textTransform',{'scale':_overlayScale,'x':_overlayOffset.dx,'y':_overlayOffset.dy}); }, child: Container(color: const Color(0xFF08090B), alignment: Alignment.center, child: _previewContent()))),
        Container(color: const Color(0xFF1A1B20), padding: const EdgeInsets.symmetric(vertical: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [IconButton(onPressed: () => _seekRelative(-5), icon: const Icon(Icons.skip_previous, color: Colors.white)), IconButton(onPressed: _togglePlayback, icon: Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: Colors.white, size: 34)), IconButton(onPressed: () => _seekRelative(5), icon: const Icon(Icons.skip_next, color: Colors.white)), const SizedBox(width: 12), Text('${_time(_video?.value.position ?? Duration.zero)} / ${_time(_video?.value.duration ?? Duration.zero)}', style: const TextStyle(color: Colors.white70, fontFeatures: []))])),
        Container(color:const Color(0xFF17181C),height:235,child:Column(children:[
          Padding(padding:const EdgeInsets.fromLTRB(10,5,8,2),child:Row(children:[const Text('Timeline',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),const Spacer(),Text('${widget.project.mediaPaths.length} main • ${widget.project.audioPaths.length} audio • ${_stickerOperations.length} stickers',style:const TextStyle(color:Colors.white54,fontSize:11)),IconButton(tooltip:'Add main media',onPressed:()=>_importMedia(),icon:const Icon(Icons.add_circle_outline,color:Colors.white,size:20))])),
          Expanded(child:SingleChildScrollView(child:Column(children:[
            _timelineLane('MAIN',children:[_frontRestoreTarget(),if(widget.project.mediaPaths.isEmpty)_emptyTimeline() else ...widget.project.mediaPaths.map(_timelineClip),_endRestoreTarget()],color:const Color(0xFF39424D)),
            _timelineLane('OVERLAY',children:[if(widget.project.editOperations.any((op)=>op['kind']=='text'))_textTimelineClip(),...widget.project.editOperations.where((op)=>op['kind']=='imageOverlay').map((op)=>_overlayTimelineClip(op)),_addLaneItem('Image +',_pickImageOverlay),_addLaneItem('Text +',()=>_addText())],color:const Color(0xFF55435F)),
            _timelineLane('AUDIO',children:[...widget.project.audioPaths.map(_audioClip),_addLaneItem('Audio +',()=>_importMedia(audio:true))],color:const Color(0xFF25463E)),
            _timelineLane('STICKERS',children:[..._stickerOperations.map(_stickerTimelineClip),_addLaneItem('Sticker +',_stickerPicker)],color:const Color(0xFF664C2E)),
            _timelineLane('FILTERS',children:[...widget.project.editOperations.where((op)=>op['kind']=='filters').map((op)=>_operationTimelineClip(op,'Filter')), _addLaneItem('Filter +',()=>_showFeaturePicker('Filters'))],color:const Color(0xFF314D70)),
            _timelineLane('EFFECTS',children:[...widget.project.editOperations.where((op)=>op['kind']=='effects').map((op)=>_operationTimelineClip(op,'Effect')), _addLaneItem('Effect +',()=>_showFeaturePicker('Effects'))],color:const Color(0xFF563F65)),
            _timelineLane('ANIM',children:[...widget.project.editOperations.where((op)=>op['kind']=='animations').map((op)=>_operationTimelineClip(op,'Animation')), _addLaneItem('Anim +',()=>_showFeaturePicker('Animations'))],color:const Color(0xFF66513A)),
            if(widget.project.removedMedia.isNotEmpty)_timelineLane('RESTORE',children:widget.project.removedMedia.map(_deletedClip).toList(),color:const Color(0xFF484848)),
            if(widget.project.editOperations.any((op)=>op['kind']=='split'))_timelineLane('SPLITS',children:widget.project.editOperations.where((op)=>op['kind']=='split').map(_splitTimelineClip).toList(),color:const Color(0xFF773F3F)),
          ]))) ])),
        Container(color: const Color(0xFF202126), height: 92, child: Column(children: [Expanded(child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: _contextTools.map(_toolButton).toList())), Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('Swipe tools • select a clip before editing', style: TextStyle(color: Colors.white.withOpacity( .45), fontSize: 10)))])),
      ])),
    );
  }
  String _time(Duration d) { final s=d.inSeconds; return '${(s~/60).toString().padLeft(2,'0')}:${(s%60).toString().padLeft(2,'0')}'; }
  Future<void> _seekRelative(int sec) async { if(_video==null) return; final next=_video!.value.position+Duration(seconds:sec); await _video!.seekTo(next<Duration.zero?Duration.zero:next); }
  Future<void> _attemptExport() async {
    if(widget.project.exportBlockedFeatures.isNotEmpty){bool pro=false;try{pro=(await PixcutApi.entitlement())['pro']==true;}catch(_){}if(pro){widget.project.exportBlockedFeatures.clear();await _commitProject();}else{await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Pro features in this project'),content:Text('This project includes ${widget.project.exportBlockedFeatures.join(', ')} beyond the trial. Export requires a verified PixaCut Pro subscription.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Keep editing')),FilledButton(onPressed:(){Navigator.pop(ctx);Navigator.push(context,MaterialPageRoute(builder:(_)=>const ProInfoPage()));},child:const Text('Explore Pro'))]));return;}}
    if(widget.project.mediaPaths.isEmpty){_toast('Add media before exporting.');return;}
    final status=ValueNotifier<String>('Preparing export…');final cancelRequested=ValueNotifier<bool>(false);String? error;
    showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(title:const Text('Export project'),content:Column(mainAxisSize:MainAxisSize.min,children:[const CircularProgressIndicator(),const SizedBox(height:16),ValueListenableBuilder<String>(valueListenable:status,builder:(_,v,__)=>Text(v,textAlign:TextAlign.center)),const SizedBox(height:8),const Text('Media is uploaded to your configured PixaCut render server, processed, and downloaded for sharing.',style:TextStyle(fontSize:12))]),actions:[TextButton(onPressed:()=>cancelRequested.value=true,child:const Text('Cancel export'))]));
    try{await PixcutApi.exportProject(widget.project,onStatus:(v){status.value=v;},cancelRequested:cancelRequested);error=null;}catch(e){error=e.toString();}finally{status.dispose();cancelRequested.dispose();if(mounted)Navigator.of(context).pop();}
    if(!mounted)return;if(error!=null)_toast(error);else _toast('Export complete. Use the share/save sheet to store your file.');
  }
  String _catalogDescription(String category,String name) {
    if(category=='Filters') return switch(name){
      'Warm Cinema'=>'Warm highlights and softer cinematic contrast.', 'Cool Cinema'=>'Cool blue shadows and restrained warmth.',
      'Golden Hour'=>'Sunlit amber highlights.', 'Soft Pastel'=>'Lower contrast with lifted pastel tones.',
      'Vintage Film'=>'Faded color and warm film-like tone.', 'Mono Noir'=>'Black-and-white luminance.',
      'High Contrast'=>'Punchier highlights and darker shadows.', 'Matte Fade'=>'Lifted blacks and muted color.',
      'Clean Studio'=>'Subtle neutral brightness and clarity.', 'Dream Glow'=>'Soft, airy pastel warmth.',
      'Sunset Boost'=>'Warm reds and amber tones.', 'Ocean Blue'=>'Cool blue/cyan emphasis.',
      'Forest Green'=>'Green-forward natural tone.', 'Rose Tint'=>'Soft pink/red tint.',
      'Amber Grain'=>'Warm amber tone; grain is not simulated in this filter.', 'Silver Screen'=>'Neutral monochrome-like desaturation.',
      'Night Neon'=>'Cool neon contrast.', 'Lush Portrait'=>'Slightly brighter, saturated natural colors.',
      'Muted Earth'=>'Earthy, desaturated tones.', 'Crisp Detail'=>'Increased contrast approximation.',
      'Retro 90s'=>'Muted retro color shift.', 'Polaroid'=>'Warm faded color with lifted tones.',
      'Cloud Soft'=>'Bright pastel softness.', 'Moody Slate'=>'Cooler, darker cinematic tone.',
      'Bright Pop'=>'Higher saturation/brightness approximation.','Arctic Glass'=>'Cool, icy blue highlights.','Cobalt Night'=>'Deep blue low-light recipe.','Peach Skin'=>'Warm peach skin-tone inspired palette.','Sage Calm'=>'Muted green, low-contrast recipe.','Lavender Haze'=>'Soft lavender highlights.','Desert Dust'=>'Warm dusty beige palette.','Tokyo Neon'=>'Neon pink and blue city tone.','Bleach Bypass'=>'Low-saturation, high-contrast film look.','Copper Tone'=>'Copper warmth and muted blues.','Blue Hour'=>'Cool twilight blues.','Soft Focus'=>'Gentle contrast and brightness.','Rich Shadow'=>'Deepened shadows.','Editorial'=>'Neutral editorial color.','Creamy Highlights'=>'Soft warm highlight recipe.','Teal & Orange'=>'Teal shadows and orange warmth approximation.','Faded Memories'=>'Muted, lifted vintage tones.','Candy Color'=>'Bright playful saturation.','Film Negative'=>'Inverted-film-inspired palette approximation.','Autumn Leaves'=>'Warm orange and brown tones.','Spring Bloom'=>'Fresh green and pink palette.','Deep Ocean'=>'Deep cool blue.','Rainy Day'=>'Muted cool gray-blue.','Candlelight'=>'Warm amber illumination.','Minimal Gray'=>'Near-monochrome neutral.','Rose Gold'=>'Warm pink-gold highlights.', _=>'Color preview recipe.'};
    if(category=='Effects') return switch(name){
      'Glow'=>'Bright radial glow overlay (preview approximation).','Soft Blur'=>'Gaussian blur preview.',
      'Motion Blur'=>'Directional-looking blur approximation.','Film Grain'=>'Static speckle overlay preview.',
      'Light Leak'=>'Warm radial light overlay.','Vignette'=>'Darkened edges.','Chromatic Shift'=>'Small RGB tint-shift approximation.',
      'Lens Flare'=>'Soft bright flare overlay.','Pixelate'=>'Pixel-grid overlay approximation.','Scan Lines'=>'Horizontal line overlay.',
      'Glitch'=>'Static RGB stripe overlay.','Ripple'=>'Concentric ripple rings (overlay).','Wave Warp'=>'Blur approximation; geometric warping not rendered.',
      'Radial Blur'=>'Blur approximation, not a true radial blur.','Sharpen'=>'Contrast-sharpening approximation.','Dust'=>'Static dust speckles.',
      'Bokeh'=>'Outline circles overlay.','Edge Sketch'=>'Inverted-edge-like color approximation.','Prism'=>'Colored gradient overlay.',
      'Color Splash'=>'Saturation/contrast approximation; selective color is not implemented.','Shadow Depth'=>'Drop shadow preview.',
      'Glow Trails'=>'Colored trail-like overlay (static preview).','Frosted Glass'=>'Blurred glass approximation.','Miniature'=>'Soft focus miniature approximation.',
      'Halftone'=>'Dot-pattern overlay.','Posterize'=>'Contrast boost preview; discrete color-level posterization is not implemented.','Solarize'=>'Invert-like preview; threshold solarization is not implemented.','Emboss'=>'Relief-like color treatment approximation.','Invert'=>'Invert-like color matrix.','Thermal Map'=>'False-color thermal approximation.','Night Vision'=>'Green-tinted night-vision approximation.','Noise'=>'Static noise speckles.','Double Exposure'=>'Two-color blend overlay approximation.','Mirror'=>'Horizontal mirror.','Kaleidoscope'=>'Bokeh overlay approximation; mirrored kaleidoscope geometry is not rendered.','Swirl'=>'Blur approximation; swirl geometry is not rendered.','Liquify Preview'=>'Soft blur approximation; mesh deformation is not rendered.','Dream Blur'=>'Soft blur.','Bloom'=>'Bright radial bloom overlay.','Lens Distortion'=>'Radial ring overlay; source-image lens warping is not rendered.','Fish Eye'=>'Circular magnification approximation; radial lens warping is not rendered.','Tunnel'=>'Perspective ring-and-spoke overlay.','Water Reflection'=>'Blue reflection gradient overlay.','Paper Texture'=>'Dust texture approximation.','Old TV'=>'Coarse scanlines and flicker overlay.','VHS'=>'Horizontal chroma-bar overlay.','3D Anaglyph'=>'Color-channel offset approximation.','Soft Focus'=>'Light blur.','Color Bleed'=>'Color-channel blend approximation.','Comic'=>'Halftone overlay.',_=>'Effect preview.'};
    return switch(name){
      'Fade In'=>'Opacity rises from 0 to 1.','Fade Out'=>'Opacity falls from 1 to 0.',
      'Zoom In'=>'Scale grows into frame.','Zoom Out'=>'Scale reduces from enlarged state.',
      'Slide Left'=>'Moves left across the sample.','Slide Right'=>'Moves right across the sample.',
      'Slide Up'=>'Moves upward.','Slide Down'=>'Moves downward.','Pop'=>'Elastic scale-in.','Bounce'=>'Vertical bounce.',
      'Rotate In'=>'Rotates into view.','Rotate Out'=>'Rotates away.','Blur In'=>'Blur clears as the sample appears.',
      'Blur Out'=>'Blur increases as the sample disappears.','Pulse'=>'Repeated scale pulse.','Shake'=>'Horizontal shake.',
      'Wipe Left'=>'Reveal from right to left.','Wipe Right'=>'Reveal from left to right.',
      'Wipe Up'=>'Reveal from bottom upward.','Wipe Down'=>'Reveal from top downward.',
      'Swing'=>'Pendulum-like rotation.','Flip X'=>'Horizontal flip preview.','Flip Y'=>'Vertical flip preview.',
      'Drift'=>'Slow floating movement.','Spring Reveal'=>'Elastic scale reveal.','Reveal Circle'=>'Circular reveal mask.','Reveal Vertical'=>'Vertical reveal mask.','Reveal Horizontal'=>'Horizontal reveal mask.','Drop In'=>'Drops into view.','Rise In'=>'Rises into view.','Fall Out'=>'Moves downward and fades.','Swoop Left'=>'Diagonal swoop from right.','Swoop Right'=>'Diagonal swoop from left.','Elastic'=>'Elastic scale.','Heartbeat'=>'Rhythmic scale pulse.','Flash'=>'Repeated opacity flash.','Flicker'=>'Rapid opacity flicker.','Jelly'=>'Wobble and scale.','Tada'=>'Celebratory rotation and scale.','Rubber Band'=>'Elastic scale oscillation.','Tilt In'=>'Tilts into place.','Tilt Out'=>'Tilts away.','Roll In'=>'Rotates into frame.','Roll Out'=>'Rotates out.','Expand'=>'Expands into view.','Shrink'=>'Shrinks away.','Float Up'=>'Floating vertical movement.','Float Down'=>'Floating downward movement.','Zoom Pulse'=>'Repeated zoom pulse.','Spin Loop'=>'Full rotation loop.',_=>'Animation preview.'};
  }
  Widget _catalogSample(String category,String name) {
    Widget sample=PixcutRandomSampleArtwork(seed:name.hashCode,fit:BoxFit.cover);
    if(category=='Filters') {final filter=sampleFilter(name);if(filter!=null)sample=ColorFiltered(colorFilter:filter,child:sample);}
    if(category=='Effects') sample=sampleEffect(sample,name);
    if(category=='Animations') sample=sampleAnimation(sample,name,_animController);
    return ClipRRect(borderRadius:BorderRadius.circular(8),child:sample);
  }
  Future<void> _showFeaturePicker(String category) async {
    final options=ProFeatureCatalog.listFor(category);final key=category.toLowerCase();final count=await _usage.usage(key);if(!mounted)return;int displayedCount=count;
    if(category=='Animations')_animController.repeat(reverse:true);
    await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>SafeArea(child:SizedBox(height:MediaQuery.of(ctx).size.height*.86,child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(20,4,20,8),child:Row(children:[Expanded(child:Text('$category · ${options.length}',style:Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),Text('$displayedCount/${ProFeatureCatalog.freeSuccessfulUses} Pro trial uses',style:Theme.of(ctx).textTheme.labelMedium)])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:20),child:Text('25 free choices and 25 Pro choices. Pro choices have 20 successful trial applications per category; after the trial you may still apply them, but export is blocked until Pro. Samples are original bundled images and short clips; previews are approximations.',style:Theme.of(ctx).textTheme.bodySmall)),
      const SizedBox(height:6),SizedBox(height:92,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),children:List.generate(5,(i)=>SizedBox(width:132,child:Padding(padding:const EdgeInsets.all(4),child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Stack(fit:StackFit.expand,children:[PixcutSampleVideo(index:i),const Positioned(left:6,bottom:5,child:Row(children:[Icon(Icons.play_circle_fill,color:Colors.white,size:16),SizedBox(width:3),Text('Sample clip',style:TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold))]))]))))))),
      const SizedBox(height:6),Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:1.02,crossAxisSpacing:10,mainAxisSpacing:10),itemCount:options.length,itemBuilder:(ctx,i){final name=options[i];final free=ProFeatureCatalog.isFree(category,name);return Card(clipBehavior:Clip.antiAlias,child:Stack(children:[InkWell(onTap:()async{Navigator.pop(ctx);await _adjustCatalogItem(category,name,free);},child:Column(children:[Expanded(child:Padding(padding:const EdgeInsets.all(5),child:_catalogSample(category,name))),Padding(padding:const EdgeInsets.fromLTRB(8,5,8,2),child:Row(children:[Expanded(child:Text(name,style:const TextStyle(fontWeight:FontWeight.w600),maxLines:1,overflow:TextOverflow.ellipsis)),Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),decoration:BoxDecoration(color:free?Colors.green.withOpacity(.13):Colors.amber.withOpacity(.15),borderRadius:BorderRadius.circular(5)),child:Text(free?'FREE':'PRO',style:TextStyle(fontSize:9,fontWeight:FontWeight.w800,color:free?Colors.green:Colors.orange))) ])),Padding(padding:const EdgeInsets.fromLTRB(8,0,8,7),child:Text(_catalogDescription(category,name),style:Theme.of(ctx).textTheme.labelSmall,maxLines:2,overflow:TextOverflow.ellipsis))])),Positioned(right:4,top:4,child:IconButton(tooltip:'Adjust $name',style:IconButton.styleFrom(backgroundColor:Colors.black54,minimumSize:const Size(34,34),padding:EdgeInsets.zero),icon:const Icon(Icons.tune,size:17,color:Colors.white),onPressed:(){Navigator.pop(ctx);_adjustCatalogItem(category,name,free);} ))]));}))])))));
  }
  Widget _filterAtStrength(String name,Widget child,double strength){final filter=sampleFilter(name);if(filter==null||strength<=0)return child;return Stack(alignment:Alignment.center,children:[child,Opacity(opacity:strength.clamp(0,1),child:ColorFiltered(colorFilter:filter,child:child))]);}
  Widget _previewContent() {
    Widget media; final selectedRef=_selectedMediaRef;
    if(_selected=='audio')media=const Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.music_note,color:Colors.white70,size:44),SizedBox(height:10),Text('Audio track selected',style:TextStyle(color:Colors.white70))]);
    else if(selectedRef!=null&&MediaRef.video(selectedRef)) {
      if(_video!=null&&_video!.value.isInitialized&&_activeVideoRef==selectedRef)media=AspectRatio(aspectRatio:_video!.value.aspectRatio,child:VideoPlayer(_video!));
      else media=const Text('Preparing video preview…',style:TextStyle(color:Colors.white70));
    }
    else if(selectedRef!=null&&MediaRef.image(selectedRef)&&localExists(selectedRef))media=InteractiveViewer(minScale:.7,maxScale:4,child:Image(image:imageProvider(selectedRef),fit:BoxFit.contain));
    else media=Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.video_library_outlined,color:Colors.white38,size:48),const SizedBox(height:12),const Text('Preview',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),OutlinedButton.icon(onPressed:()=>_importMedia(),icon:const Icon(Icons.add),label:const Text('Import media'))]);
    if(_appliedFilter!=null){final op=widget.project.editOperations.where((o)=>o['kind']=='filters'&&((o['data'] as Map?)?['name']==_appliedFilter)).lastOrNull;final strength=((op?['data'] as Map?)?['strength'] as num?)?.toDouble()??1;final opacity=((op?['data'] as Map?)?['opacity'] as num?)?.toDouble()??1;media=_filterAtStrength(_appliedFilter!,media,strength*opacity);}
    if(_appliedEffect!=null){media=sampleEffect(media,_appliedEffect!);final op=widget.project.editOperations.where((o)=>o['kind']=='effects'&&((o['data'] as Map?)?['name']==_appliedEffect)).lastOrNull;final strength=((op?['data'] as Map?)?['strength'] as num?)?.toDouble()??1;final opacity=((op?['data'] as Map?)?['opacity'] as num?)?.toDouble()??1;media=Opacity(opacity:(strength*opacity).clamp(0,1),child:media);}
    if(_brightness!=0||_contrast!=1||_saturation!=1)media=ColorFiltered(colorFilter:_adjustmentMatrix(_brightness,_contrast,_saturation),child:media);
    if(_appliedAnimation!=null)media=sampleAnimation(media,_appliedAnimation!,_animController);if(_mediaOpacity<1&&(_selected=='video'||_selected=='image'))media=Opacity(opacity:_mediaOpacity,child:media);
    Widget overlay=GestureDetector(onTap:()=>_toolTap('Edit'),child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(border:Border.all(color:Colors.lightBlueAccent,width:1.5)),child:_textOverlayWidget()));
    if(_selected=='text'&&_appliedAnimation!=null)overlay=sampleAnimation(overlay,_appliedAnimation!,_animController);
    return Stack(alignment:Alignment.center,children:[Center(child:Transform.scale(scale:_previewZoom,child:media)),if(_selected=='text')Transform.translate(offset:_overlayOffset,child:Transform.scale(scale:_overlayScale,child:overlay)),...widget.project.editOperations.where((op)=>op['kind']=='imageOverlay').map((op){final d=Map<String,dynamic>.from(op['data'] as Map? ?? const{});final ref=d['ref']?.toString();if(ref==null||!localExists(ref))return const SizedBox.shrink();final x=(d['x'] as num?)?.toDouble()??0;final y=(d['y'] as num?)?.toDouble()??0;final sc=(d['scale'] as num?)?.toDouble()??1;final opac=(d['opacity'] as num?)?.toDouble()??1;return Positioned(left:MediaQuery.of(context).size.width*.5+x,top:MediaQuery.of(context).size.height*.18+y,child:GestureDetector(onTap:()=>setState(()=>_selected='overlay'),onScaleStart:(g){_scaleAtGestureStart=sc;},onScaleUpdate:(g){final current=Map<String,dynamic>.from(op['data'] as Map);current['scale']=(_scaleAtGestureStart*g.scale).clamp(.2,5.0);current['x']=((current['x'] as num?)?.toDouble()??0)+g.focalPointDelta.dx;current['y']=((current['y'] as num?)?.toDouble()??0)+g.focalPointDelta.dy;op['data']=current;setState(()=>_selected='overlay');},onScaleEnd:(g)=>_commitProject(),child:Opacity(opacity:opac,child:Transform.scale(scale:sc,child:MediaRef.video(ref)?(_overlayVideoControllers[ref]?.value.isInitialized==true?SizedBox(width:150,child:AspectRatio(aspectRatio:_overlayVideoControllers[ref]!.value.aspectRatio,child:VideoPlayer(_overlayVideoControllers[ref]!))):const SizedBox(width:120,height:70,child:Center(child:CircularProgressIndicator()))):Image(image:imageProvider(ref),width:130,fit:BoxFit.contain)))));}),..._stickerOperations.map((op){final d=Map<String,dynamic>.from(op['data'] as Map? ?? const{});final name=d['name']?.toString()??'';final sticker=pixcutStickers.where((s)=>s.name==name).firstOrNull;if(sticker==null)return const SizedBox.shrink();final x=(d['x'] as num?)?.toDouble()??0;final y=(d['y'] as num?)?.toDouble()??0;final scale=(d['scale'] as num?)?.toDouble()??1;return Positioned(left:MediaQuery.of(context).size.width*.5+x,top:MediaQuery.of(context).size.height*.18+y,child:GestureDetector(onTap:()=>setState(()=>_selected='sticker'),onScaleStart:(g){_stickerScaleAtGestureStart=(d['scale'] as num?)?.toDouble()??1;_activeStickerOperationId=op['at']?.toString();},onScaleUpdate:(g){if(!widget.project.editOperations.contains(op))return;final current=Map<String,dynamic>.from(op['data'] as Map);current['scale']=(_stickerScaleAtGestureStart*g.scale).clamp(.35,4.0);current['x']=((current['x'] as num?)?.toDouble()??0)+g.focalPointDelta.dx;current['y']=((current['y'] as num?)?.toDouble()??0)+g.focalPointDelta.dy;op['data']=current;setState(()=>_selected='sticker');},onScaleEnd:(g){_commitProject();},child:Opacity(opacity:(d['opacity'] as num?)?.toDouble()??1,child:animatedSticker(sticker,_animController,size:42*scale))));})]);
  }
  Widget _textOverlayWidget(){final base=TextStyle(fontFamily:_fontFamily,color:_textColor.withOpacity(_textOpacity),fontSize:24,fontWeight:_fontWeight,fontStyle:_fontStyle,shadows:_textShadow?const[Shadow(color:Colors.black54,blurRadius:4,offset:Offset(1,2))]:null);final stroke=TextStyle(fontFamily:_fontFamily,fontSize:24,fontWeight:_fontWeight,fontStyle:_fontStyle,foreground:Paint()..style=PaintingStyle.stroke..strokeWidth=_strokeWidth..color=_strokeColor??Colors.black);return Stack(children:[if(_strokeColor!=null&&_strokeWidth>0)Text(_overlayText,style:stroke),Text(_overlayText,style:base)]);}
  Future<void> _selectMedia(String ref) async {
    setState(()=>_selectedMediaRef=ref);
    if(MediaRef.video(ref)){setState(()=>_selected='video');await _loadVideoRef(ref);}else if(MediaRef.image(ref)){setState(()=>_selected='image');await _video?.pause();if(mounted)setState(()=>_playing=false);}else setState(()=>_selected='none');
  }
  Future<void> _togglePlayback() async {
    if(_video==null||!_video!.value.isInitialized){_toast('Select a video clip to play.');return;}
    if(_video!.value.isPlaying)await _video!.pause();else await _video!.play();
    if(mounted)setState(()=>_playing=_video!.value.isPlaying);
  }
  ColorFilter _adjustmentMatrix(double brightness,double contrast,double saturation){
    final c=contrast, s=saturation, b=brightness*255, offset=128*(1-c)+b;
    final r=.213,g=.715,bl=.072;
    return ColorFilter.matrix([ (r+(1-r)*s)*c, (g-g*s)*c, (bl-bl*s)*c,0,offset, (r-r*s)*c,(g+(1-g)*s)*c,(bl-bl*s)*c,0,offset, (r-r*s)*c,(g-g*s)*c,(bl+(1-bl)*s)*c,0,offset, 0,0,0,1,0 ]);
  }
  Widget _timelineLane(String label,{required List<Widget> children,required Color color})=>Container(height:54,margin:const EdgeInsets.only(bottom:3),color:color.withOpacity(.07),child:Row(children:[SizedBox(width:62,child:Text(label,style:const TextStyle(color:Colors.white60,fontSize:9,fontWeight:FontWeight.bold),textAlign:TextAlign.center)),Expanded(child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:5),children:children))]));
  Widget _addLaneItem(String label,VoidCallback tap)=>Container(width:76,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF292A30),borderRadius:BorderRadius.circular(8),border:Border.all(color:Colors.white12)),child:InkWell(onTap:tap,child:const Center(child:Icon(Icons.add,color:Colors.white70,size:20))));
  Widget _overlayTimelineClip(Map<String,dynamic> op){final d=Map<String,dynamic>.from(op['data'] as Map? ?? const{});final title=d['name']?.toString()??'Overlay';return GestureDetector(onLongPress:()=>_removeOperation(op),child:Container(width:118,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF55435F),borderRadius:BorderRadius.circular(8)),child:Row(children:[Expanded(child:InkWell(onTap:()=>setState(()=>_selected='overlay'),child:Padding(padding:const EdgeInsets.symmetric(horizontal:6,vertical:8),child:Text(title,style:const TextStyle(color:Colors.white,fontSize:10),maxLines:2,overflow:TextOverflow.ellipsis)))),IconButton(tooltip:'Overlay size, opacity and move controls',onPressed:()=>_overlayControls(op),icon:const Icon(Icons.open_with,size:17,color:Colors.white),padding:EdgeInsets.zero,constraints:const BoxConstraints(minWidth:30,minHeight:30))])));}
  Widget _operationTimelineClip(Map<String,dynamic> op,String label){final d=Map<String,dynamic>.from(op['data'] as Map? ?? const{});final name=d['name']?.toString()??label;return GestureDetector(onTap:()=>setState(()=>_selected=label.toLowerCase()),onLongPress:()=>_removeOperation(op),child:Container(width:100,margin:const EdgeInsets.only(right:5),padding:const EdgeInsets.symmetric(horizontal:5),decoration:BoxDecoration(color:label=='Filter'?const Color(0xFF314D70):label=='Effect'?const Color(0xFF563F65):const Color(0xFF66513A),borderRadius:BorderRadius.circular(8)),child:Center(child:Text(name,style:const TextStyle(color:Colors.white,fontSize:10),maxLines:2,textAlign:TextAlign.center,overflow:TextOverflow.ellipsis))));}
  Future<void> _removeOperation(Map<String,dynamic> op)async{widget.project.editOperations.remove(op);setState(_rebuildProFlags);await _commitProject();}
  Widget _stickerTimelineClip(Map<String,dynamic> op){final d=Map<String,dynamic>.from(op['data'] as Map? ??const{});final sticker=pixcutStickers.where((s)=>s.name==d['name']).firstOrNull;return GestureDetector(onTap:()=>setState(()=>_selected='sticker'),onLongPress:()=>_removeOperation(op),child:Container(width:78,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF664C2E),borderRadius:BorderRadius.circular(8)),child:Center(child:Text(sticker?.glyph??'✨',style:const TextStyle(fontSize:25)))));}
  Widget _splitTimelineClip(Map<String,dynamic> op) {
    final d=Map<String,dynamic>.from(op['data'] as Map? ?? const{});
    return LongPressDraggable<Map<String,dynamic>>(
      data:{'kind':'split','operation':op},
      feedback:Material(color:Colors.transparent,child:Container(width:80,height:40,decoration:BoxDecoration(color:const Color(0xFF773F3F),borderRadius:BorderRadius.circular(8)),child:const Center(child:Text('Merge cut',style:TextStyle(color:Colors.white))))),
      child:GestureDetector(
        onTap:()=>_seekToMs((d['atMs'] as num?)?.toInt()??0),
        child:Container(width:80,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF773F3F),borderRadius:BorderRadius.circular(8)),child:Center(child:Text('Cut ${(d['atMs'] as num? ??0).round()}ms',style:const TextStyle(color:Colors.white,fontSize:10)))),
      ),
    );
  }
  Future<void> _seekToMs(int ms)async{if(_video==null)return;await _video!.seekTo(Duration(milliseconds:ms));}
  Widget _deletedClip(Map<String,dynamic> deleted){final ref=deleted['ref']?.toString()??'';return LongPressDraggable<Map<String,dynamic>>(data:deleted,feedback:Material(color:Colors.transparent,child:Container(width:90,height:45,decoration:BoxDecoration(color:Colors.blueGrey,borderRadius:BorderRadius.circular(8)),child:const Center(child:Text('Restore clip',style:TextStyle(color:Colors.white))))),child:Container(width:90,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:Colors.blueGrey,borderRadius:BorderRadius.circular(8)),child:Center(child:Text(MediaRef.video(ref)?'Video restore':'Image restore',style:const TextStyle(color:Colors.white,fontSize:10)))));}
  Widget _frontRestoreTarget()=>DragTarget<Map<String,dynamic>>(onAcceptWithDetails:(d)=>_restoreDeleted(d.data,front:true),builder:(ctx,c,_)=>Container(width:42,margin:const EdgeInsets.only(right:4),decoration:BoxDecoration(border:Border.all(color:c.isNotEmpty?Colors.greenAccent:Colors.white24),borderRadius:BorderRadius.circular(6)),child:const Center(child:Text('⇤',style:TextStyle(color:Colors.white,fontSize:20)))));
  Widget _endRestoreTarget()=>DragTarget<Map<String,dynamic>>(onAcceptWithDetails:(d)=>_restoreDeleted(d.data,front:false),builder:(ctx,c,_)=>Container(width:42,margin:const EdgeInsets.only(right:4),decoration:BoxDecoration(border:Border.all(color:c.isNotEmpty?Colors.greenAccent:Colors.white24),borderRadius:BorderRadius.circular(6)),child:const Center(child:Text('⇥',style:TextStyle(color:Colors.white,fontSize:20)))));
  Future<void> _restoreDeleted(Map<String,dynamic> item,{required bool front})async{if(item['kind']=='split'){final op=item['operation'];if(op is Map){widget.project.editOperations.remove(op);setState(_rebuildProFlags);await _commitProject();_toast('Split removed; adjacent segments merged');}return;}final ref=item['ref']?.toString();if(ref==null||widget.project.mediaPaths.contains(ref))return;final index=(item['index'] as num?)?.toInt()??widget.project.mediaPaths.length;setState(() { widget.project.removedMedia.remove(item); widget.project.mediaPaths.insert(front?0:index.clamp(0,widget.project.mediaPaths.length).toInt(),ref);_selectedMediaRef=ref;_selected=MediaRef.video(ref)?'video':'image'; });if(MediaRef.video(ref))await _loadVideoRef(ref);await _commitProject();_toast('Clip restored to main timeline');}
  Widget _emptyTimeline()=>Container(width:190,margin:const EdgeInsets.only(right:8),decoration:BoxDecoration(color:const Color(0xFF25262B),borderRadius:BorderRadius.circular(10)),child:InkWell(onTap:()=>_importMedia(),child:const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.add,color:Colors.white70),Text('Import media',style:TextStyle(color:Colors.white70,fontSize:12))]))));
  Future<void> _clipMenu(String ref) async {
    final action=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[ListTile(leading:const Icon(Icons.edit),title:const Text('Trim clip'),onTap:()=>Navigator.pop(ctx,'trim')),ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Remove (recoverable)'),onTap:()=>Navigator.pop(ctx,'remove'))])));
    if(action=='trim'){_trimDialog();return;} if(action!='remove')return;
    final originalIndex=widget.project.mediaPaths.indexOf(ref);setState(() { widget.project.mediaPaths.remove(ref); widget.project.removedMedia.add({'ref':ref,'index':originalIndex,'deletedAt':DateTime.now().toIso8601String()}); });
    if(_selectedMediaRef==ref){_selectedMediaRef=widget.project.mediaPaths.lastOrNull;_selected=_selectedMediaRef==null?'none':MediaRef.video(_selectedMediaRef!)?'video':'image';}
    if(_activeVideoRef==ref){await _video?.dispose();_video=null;releaseVideoRef(ref);_activeVideoRef=null;}
    if(_selectedMediaRef!=null&&MediaRef.video(_selectedMediaRef!))await _loadVideoRef(_selectedMediaRef!);else{await _video?.pause();if(mounted)setState(()=>_playing=false);}
    await _commitProject();
  }
  Widget _timelineClip(String path) => DragTarget<String>(onAcceptWithDetails:(details){capacitorHapticLight();final from=widget.project.mediaPaths.indexOf(details.data),to=widget.project.mediaPaths.indexOf(path);if(from<0||to<0||from==to)return;setState(()=>widget.project.mediaPaths.insert(to,widget.project.mediaPaths.removeAt(from)));_commitProject();},builder:(context,candidates,rejected)=>LongPressDraggable<String>(data:path,feedback:Material(color:Colors.transparent,child:SizedBox(width:110,height:48,child:Container(decoration:BoxDecoration(color:const Color(0xFF39424D),borderRadius:BorderRadius.circular(8)),child:Icon(MediaRef.video(path)?Icons.movie:Icons.image,color:Colors.white,size:24)))) ,childWhenDragging:Container(width:110,margin:const EdgeInsets.only(right:5),color:Colors.black26),child:Container(width:110,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF39424D),border:Border.all(color:_selected==(MediaRef.video(path)?'video':'image')?Colors.lightBlueAccent:Colors.transparent,width:2),borderRadius:BorderRadius.circular(8)),child:Stack(children:[InkWell(onTap:()=>_selectMedia(path),child:Center(child:Icon(MediaRef.video(path)?Icons.movie:Icons.image,color:Colors.white70))),Positioned(right:0,top:0,child:PopupMenuButton<String>(padding:EdgeInsets.zero,icon:const Icon(Icons.more_vert,color:Colors.white,size:16),onSelected:(v){if(v=='remove')_clipMenu(path);if(v=='select')_selectMedia(path);},itemBuilder:(_)=>const[PopupMenuItem(value:'select',child:Text('Select clip')),PopupMenuItem(value:'remove',child:Text('Remove / restore'))]))]))));
  Widget _textTimelineClip()=>GestureDetector(onTap:()=>setState(()=>_selected='text'),onLongPress:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Remove text layer'),onTap:()async{Navigator.pop(ctx);widget.project.editOperations.removeWhere((op)=>op['kind']=='text'||op['kind']=='textTransform'||op['kind']=='textPosition'||op['kind']=='font'||op['kind']=='textStyle'||op['kind']=='textColor'||op['kind']=='textStroke'||op['kind']=='textShadow');setState(_rebuildProFlags);await _commitProject();}))),child:Container(width:100,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF55435F),border:Border.all(color:_selected=='text'?Colors.lightBlueAccent:Colors.transparent,width:2)),child:const Center(child:Text('TEXT',style:TextStyle(color:Colors.white,fontWeight:FontWeight.bold)))));
  Widget _audioClip(String path)=>GestureDetector(onTap:()=>setState(() {_selected='audio';_selectedAudioRef=path;}),onLongPress:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Remove audio track'),onTap:()async{Navigator.pop(ctx);widget.project.audioPaths.remove(path);widget.project.editOperations.removeWhere((op)=>((op['kind']=='audioImport'||op['kind']=='audioVoiceover'||op['kind']=='audioExtract')&&(op['data'] as Map)['ref']==path));setState(_rebuildProFlags);await _commitProject();}))),child:Container(width:120,margin:const EdgeInsets.only(right:5),decoration:BoxDecoration(color:const Color(0xFF25463E),border:Border.all(color:_selected=='audio'?Colors.lightBlueAccent:Colors.transparent,width:2)),child:const Center(child:Icon(Icons.music_note,color:Colors.white70))));
  Widget _toolButton(String tool){final icons={'Media':Icons.add_photo_alternate_outlined,'Overlay':Icons.layers_outlined,'Stickers':Icons.emoji_emotions_outlined,'Audio':Icons.music_note,'Text':Icons.text_fields,'Effects':Icons.auto_awesome,'Filters':Icons.filter_vintage,'Canvas':Icons.crop_16_9,'Overlay':Icons.layers,'Adjust':Icons.tune,'Trim':Icons.content_cut,'Split':Icons.call_split,'Speed':Icons.speed,'Volume':Icons.volume_up,'Animation':Icons.animation,'Crop':Icons.crop,'Font':Icons.font_download,'Style':Icons.palette,'Color':Icons.color_lens,'Stroke':Icons.border_color,'Shadow':Icons.blur_on,'Position':Icons.open_with,'Opacity':Icons.opacity,'Replace':Icons.swap_horiz,'Fade':Icons.gradient,'Equalizer':Icons.equalizer,'Denoise':Icons.graphic_eq,'Extract':Icons.audiotrack,'More':Icons.more_horiz,'Export settings':Icons.settings,'Aspect ratio':Icons.aspect_ratio,'Rotate':Icons.rotate_90_degrees_ccw,'Flip':Icons.flip,'Canvas color':Icons.format_color_fill,'Undo':Icons.undo,'Redo':Icons.redo,'Camera':Icons.camera_alt_outlined,'Voiceover recording':Icons.mic,'Audio library':Icons.library_music};final active=_activeTool==tool;return SizedBox(width:68,child:InkWell(onTap:()=>_toolTap(tool),borderRadius:BorderRadius.circular(10),child:Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text(tool,style:TextStyle(color:active?Colors.white:Colors.white60,fontSize:9,fontWeight:FontWeight.w600),maxLines:1,overflow:TextOverflow.ellipsis),const SizedBox(height:4),Icon(icons[tool]??Icons.tune,color:active?Colors.white:Colors.white70,size:23)]))));}
}
extension _LastOrNull<T> on Iterable<T>{T? get lastOrNull=>isEmpty?null:last;}
