import 'dart:convert';

class PixcutProject {
  PixcutProject({required this.id, required this.title, required this.createdAt, required this.updatedAt, List<String>? mediaPaths, this.kind = 'video', this.durationSeconds = 0, List<String>? appliedProFeatures, List<String>? exportBlockedFeatures, List<String>? audioPaths, List<Map<String, dynamic>>? editOperations, List<Map<String, dynamic>>? redoOperations, List<Map<String, dynamic>>? removedMedia}) : removedMedia = removedMedia ?? <Map<String,dynamic>>[], mediaPaths = mediaPaths ?? <String>[], appliedProFeatures = appliedProFeatures ?? <String>[], exportBlockedFeatures = exportBlockedFeatures ?? <String>[], audioPaths = audioPaths ?? <String>[], editOperations = editOperations ?? <Map<String, dynamic>>[], redoOperations = redoOperations ?? <Map<String, dynamic>>[];
  final String id;
  String title;
  final DateTime createdAt;
  DateTime updatedAt;
  List<String> mediaPaths;
  String kind;
  int durationSeconds;
  List<String> appliedProFeatures;
  List<String> exportBlockedFeatures;
  List<String> audioPaths;
  List<Map<String, dynamic>> editOperations;
  List<Map<String, dynamic>> redoOperations;
  List<Map<String, dynamic>> removedMedia;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String(),
    'mediaPaths': mediaPaths, 'kind': kind, 'durationSeconds': durationSeconds, 'appliedProFeatures': appliedProFeatures, 'exportBlockedFeatures': exportBlockedFeatures, 'audioPaths': audioPaths, 'editOperations': editOperations, 'redoOperations': redoOperations, 'removedMedia': removedMedia,
  };
  factory PixcutProject.fromJson(Map<String, dynamic> json) => PixcutProject(
    id: json['id'] as String,
    title: json['title'] as String? ?? 'Untitled project',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
    mediaPaths: (json['mediaPaths'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    kind: json['kind'] as String? ?? 'video', durationSeconds: json['durationSeconds'] as int? ?? 0,
    appliedProFeatures: (json['appliedProFeatures'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    exportBlockedFeatures: (json['exportBlockedFeatures'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    audioPaths: (json['audioPaths'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    editOperations: (json['editOperations'] as List<dynamic>? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    redoOperations: (json['redoOperations'] as List<dynamic>? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    removedMedia: (json['removedMedia'] as List<dynamic>? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
  );
  static String encodeList(List<PixcutProject> items) => jsonEncode(items.map((p) => p.toJson()).toList());
  static List<PixcutProject> decodeList(String source) => (jsonDecode(source) as List<dynamic>).map((e) => PixcutProject.fromJson(e as Map<String, dynamic>)).toList();
}
