import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import '../models/project.dart';
import 'media_bytes.dart';
import 'media_upload.dart';
import 'export_download.dart';
import 'package:mime/mime.dart';
import 'package:uuid/uuid.dart';

class PixcutApiException implements Exception {final String message;final int? status;PixcutApiException(this.message,[this.status]);@override String toString()=>message;}
class PixcutApi {
 static const compileBase=String.fromEnvironment('PIX_API_BASE_URL',defaultValue:'');
 static const _secure=FlutterSecureStorage();
 static Future<String> _deviceId()async{var id=await _secure.read(key:'pixcut_device_id');if(id==null||id.length<12){id=const Uuid().v4()+const Uuid().v4();await _secure.write(key:'pixcut_device_id',value:id);}return id;}
 static Future<String> base() async {final p=await SharedPreferences.getInstance();final saved=(p.getString('pixcut_api_base')??'').trim();return (saved.isNotEmpty?saved:compileBase).trim().replaceAll(RegExp(r'/+$'), '');}
 static Future<String> _token() async {final u=FirebaseAuth.instance.currentUser;if(u==null)throw PixcutApiException('Sign in with Google to use cloud export.');final t=await u.getIdToken();if(t==null||t.isEmpty)throw PixcutApiException('Authentication token unavailable. Please sign in again.');return t;}
 static Future<Map<String,String>> _headers() async => {'Authorization':'Bearer ${await _token()}'};
 static Future<Map<String,dynamic>> consumeTrial(String feature,String projectId,String operationId) async {final b=await base();if(b.isEmpty)return {'trialAvailable':false,'offline':true};final h=await _headers();final r=await http.post(Uri.parse('$b/api/trials/consume'),headers:{...h,'Content-Type':'application/json'},body:jsonEncode({'feature':feature,'projectId':projectId,'operationId':operationId,'deviceId':await _deviceId()}));if(r.statusCode!=200)throw PixcutApiException('Trial usage service failed (${r.statusCode}).',r.statusCode);return jsonDecode(r.body) as Map<String,dynamic>;}
 static Future<Map<String,dynamic>> entitlement() async {final b=await base();if(b.isEmpty)throw PixcutApiException('API base URL is not configured.');final r=await http.get(Uri.parse('$b/api/me/entitlement?deviceId=${Uri.encodeQueryComponent(await _deviceId())}'),headers:await _headers());if(r.statusCode!=200)throw PixcutApiException('Entitlement request failed.',r.statusCode);return jsonDecode(r.body) as Map<String,dynamic>;}
 static Future<String> _upload(String base,String ref,String filename) async {final request=http.MultipartRequest('POST',Uri.parse('$base/api/media'));request.headers.addAll(await _headers());request.files.add(await mediaMultipart(ref,filename,lookupMimeType(filename)??'application/octet-stream'));final response=await request.send();final body=await response.stream.bytesToString();if(response.statusCode!=200)throw PixcutApiException('Media upload failed (${response.statusCode}): $body',response.statusCode);return (jsonDecode(body) as Map<String,dynamic>)['assetId'] as String;}
 static String _filename(String ref,int index){String tail=ref.split('/').last;if(ref.startsWith('hive:')){final mime=ref.split(':')[1];final ext=switch(mime){'video/mp4'=>'.mp4','video/webm'=>'.webm','video/quicktime'=>'.mov','video/3gpp'=>'.3gp','audio/webm'=>'.webm','audio/ogg'=>'.ogg','audio/mpeg'=>'.mp3','audio/wav'=>'.wav','audio/mp4'=>'.m4a','image/png'=>'.png','image/webp'=>'.webp','image/gif'=>'.gif',_=>'.jpg'};tail='media_$index$ext';}else if(ref.startsWith('data:')){final mime=ref.substring(5,ref.indexOf(';'));final ext=mime.contains('video')?(mime.contains('webm')?'.webm':mime.contains('quicktime')?'.mov':'.mp4'):mime.contains('audio')?(mime.contains('webm')?'.webm':mime.contains('ogg')?'.ogg':mime.contains('mpeg')?'.mp3':'.m4a'):(mime.contains('png')?'.png':mime.contains('webp')?'.webp':'.jpg');tail='media_$index$ext';}final clean=tail.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');return clean.substring(0,clean.length.clamp(1,80).toInt());}
 static Future<void> deleteAccount() async {final b=await base();if(b.isEmpty)throw PixcutApiException('Account deletion endpoint is not configured.');final r=await http.post(Uri.parse('$b/api/account/delete'),headers:await _headers());if(r.statusCode!=200)throw PixcutApiException('Server account deletion failed (${r.statusCode}).');}
 static Future<void> _deleteUploaded(String base,String assetId,Map<String,String> headers) async {try{await http.delete(Uri.parse('$base/api/media/$assetId'),headers:headers);}catch(_){}}
 static Future<Map<String,dynamic>> cancelRender(String jobId) async {final b=await base();final r=await http.post(Uri.parse('$b/api/render/$jobId/cancel'),headers:await _headers());if(r.statusCode!=200)throw PixcutApiException('Could not cancel render (${r.statusCode}).');return jsonDecode(r.body) as Map<String,dynamic>;}
 static Future<String> aiRequest({required String provider,required String endpoint,required String model,required String apiKey,required String prompt}) async {final b=await base();if(b.isEmpty)throw PixcutApiException('Configure the PixaCut API URL first.');final r=await http.post(Uri.parse('$b/api/ai/request'),headers:{...await _headers(),'Content-Type':'application/json'},body:jsonEncode({'provider':provider,'baseUrl':endpoint,'model':model,'apiKey':apiKey,'prompt':prompt}));if(r.statusCode!=200)throw PixcutApiException('AI provider request failed (${r.statusCode}): ${r.body}');final data=jsonDecode(r.body) as Map<String,dynamic>;return data['result']?.toString()??'No response text.';}
 static Future<void> exportProject(PixcutProject project,{required void Function(String) onStatus,ValueNotifier<bool>? cancelRequested}) async {
  final b=await base();
  if(b.isEmpty)throw PixcutApiException('Configure the PixaCut API URL in Settings or compile with --dart-define=PIX_API_BASE_URL=https://api.yourdomain.com');
  onStatus('Authenticating…');
  final h=await _headers();
  final mediaIds=<String>[];
  final audioIds=<String>[];
  bool renderStarted=false;
  void checkCancel(){if(cancelRequested?.value==true)throw PixcutApiException('Export cancelled.');}
  onStatus('Uploading project media…');
  try{
    for(var i=0;i<project.mediaPaths.length;i++){
      checkCancel();
      mediaIds.add(await _upload(b,project.mediaPaths[i],_filename(project.mediaPaths[i],i)));
    }
    for(var i=0;i<project.audioPaths.length;i++){
      checkCancel();
      audioIds.add(await _upload(b,project.audioPaths[i],_filename(project.audioPaths[i],i+project.mediaPaths.length)));
    }
    checkCancel();
    final prefs=await SharedPreferences.getInstance();
    final settings={'ratio':prefs.getString('pixcut_export_ratio')??'16:9','resolution':prefs.getString('pixcut_export_resolution')??'1080p','fps':prefs.getInt('pixcut_export_fps')??30,'codec':prefs.getString('pixcut_export_codec')??'h264','quality':prefs.getString('pixcut_export_quality')??'standard'};
    onStatus('Starting render…');
    final start=await http.post(Uri.parse('$b/api/render/start'),headers:{...h,'Content-Type':'application/json'},body:jsonEncode({'project':project.toJson(),'mediaAssetIds':mediaIds,'audioAssetIds':audioIds,'settings':settings}));
    if(start.statusCode!=202)throw PixcutApiException('Render rejected (${start.statusCode}): ${start.body}',start.statusCode);
    final renderJobId=(jsonDecode(start.body) as Map<String,dynamic>)['jobId'] as String;
    renderStarted=true;
    var status='queued';
    for(var attempt=0;attempt<900;attempt++){
      await Future<void>.delayed(const Duration(seconds:2));
      if(cancelRequested?.value==true){
        onStatus('Cancelling render…');
        await cancelRender(renderJobId);
      }
      final poll=await http.get(Uri.parse('$b/api/render/$renderJobId'),headers:h);
      if(poll.statusCode!=200)throw PixcutApiException('Render status unavailable.');
      final d=jsonDecode(poll.body) as Map<String,dynamic>;
      status=d['status'] as String;
      onStatus(status=='rendering'?'Rendering project…':status=='queued'?'Waiting for render worker…':status=='cancelling'?'Cancelling…':'Preparing file…');
      if(status=='complete')break;
      if(status=='failed')throw PixcutApiException('Render failed. Please try a shorter project or lower export settings.');
      if(status=='cancelled')throw PixcutApiException('Export cancelled.');
    }
    if(status!='complete'){
      await cancelRender(renderJobId).catchError((_)=> <String,dynamic>{});
      throw PixcutApiException('Render timed out and cancellation was requested.');
    }
    onStatus('Downloading export…');
    final filename='${project.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_')}.${project.kind=='image'?'png':'mp4'}';
    await downloadShareUrl('$b/api/render/$renderJobId/download',h,filename);
  }finally{
    if(!renderStarted){for(final id in [...mediaIds,...audioIds])await _deleteUploaded(b,id,h);}
  }
 }

}
