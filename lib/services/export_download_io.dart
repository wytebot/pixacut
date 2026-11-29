import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share.dart';
Future<void> downloadShareUrl(String url,Map<String,String> headers,String filename) async {final client=http.Client();try{final req=http.Request('GET',Uri.parse(url))..headers.addAll(headers);final response=await client.send(req);if(response.statusCode!=200)throw Exception('Export download failed (${response.statusCode}).');final dir=await getTemporaryDirectory();final file=File('${dir.path}/$filename');await response.stream.pipe(file.openWrite());await Share.shareXFiles([XFile(file.path,name:filename,mimeType:filename.endsWith('.png')?'image/png':'video/mp4')],text:'Exported with PixaCut');}finally{client.close();}}
