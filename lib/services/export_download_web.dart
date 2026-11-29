import 'package:http/http.dart' as http;
import 'package:share_plus/share.dart';
import 'dart:convert';
import 'capacitor_bridge.dart';
Future<void> downloadShareUrl(String url,Map<String,String> headers,String filename) async {final r=await http.get(Uri.parse(url),headers:headers);if(r.statusCode!=200)throw Exception('Export download failed (${r.statusCode}).');final mime=filename.endsWith('.png')?'image/png':'video/mp4';if(await capacitorIsAvailable()&&await capacitorShareExport(filename,mime,base64Encode(r.bodyBytes)))return;await Share.shareXFiles([XFile.fromData(r.bodyBytes,name:filename,mimeType:mime)],text:'Exported with PixaCut');}
