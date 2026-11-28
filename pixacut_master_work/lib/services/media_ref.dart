import 'dart:convert';

/// Cross-platform media references. Web picks are stored as data URLs in the
/// starter; production projects should migrate large web assets to IndexedDB.
class MediaRef {
  static String dataUrl(List<int> bytes, String mime) => 'data:$mime;base64,${base64Encode(bytes)}';
  static bool isDataUrl(String value) => value.startsWith('data:');
  static String mime(String path) {
    if (path.startsWith('data:')) return path.substring(5).split(';').first;
    if (path.startsWith('hive:')) { final pieces = path.split(':'); if (pieces.length >= 3) return pieces[1]; }
    final ext = path.toLowerCase().split('.').last;
    return switch (ext) {
      'png' => 'image/png', 'jpg' || 'jpeg' => 'image/jpeg', 'gif' => 'image/gif',
      'webp' => 'image/webp', 'mp3' => 'audio/mpeg', 'wav' => 'audio/wav',
      'm4a' => 'audio/mp4', 'aac' => 'audio/aac', 'ogg' => 'audio/ogg',
      'mov' => 'video/quicktime', 'webm' => 'video/webm', 'm4v' => 'video/x-m4v', '3gp' => 'video/3gpp', '3g2' => 'video/3gpp2', 'mkv' => 'video/x-matroska', 'avi' => 'video/x-msvideo', 'mpeg' || 'mpg' => 'video/mpeg', _ => 'video/mp4',
    };
  }
  static String extension(String path) => path.toLowerCase().split('.').last;
  static bool video(String p) => (p.startsWith('hive:') || p.startsWith('data:')) ? mime(p).startsWith('video/') : const ['mp4','mov','m4v','mkv','webm','avi','3gp','3g2','mpeg','mpg','ts'].contains(extension(p));
  static bool audio(String p) => (p.startsWith('hive:') || p.startsWith('data:')) ? mime(p).startsWith('audio/') : const ['mp3','wav','m4a','aac','ogg','flac'].contains(extension(p));
  static bool image(String p) => (p.startsWith('hive:') || p.startsWith('data:')) ? mime(p).startsWith('image/') : const ['png','jpg','jpeg','gif','webp','bmp','heic','heif','tif','tiff'].contains(extension(p));
}
