import 'dart:js_interop';
import 'package:web/web.dart' as web;
void revokeMediaBlob(String ref){if(ref.startsWith('blob:'))web.URL.revokeObjectURL(ref);}
