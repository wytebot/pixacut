import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
Future<void> downloadShareUrl(String url,Map<String,String> headers,String filename) async {final r=await http.get(Uri.parse(url),headers:headers);if(r.statusCode!=200)throw Exception('Export download failed.');await Share.shareXFiles([XFile.fromData(r.bodyBytes,name:filename,mimeType:filename.endsWith('.png')?'image/png':'video/mp4')],text:'Exported with PixaCut');}
