import 'dart:convert';

/// Non-destructive operation metadata used by project edit history.
class EditOperation {
  EditOperation({required this.id, required this.category, required this.name,
    this.parameters = const {}, required this.createdAt});
  final String id;
  final String category;
  final String name;
  final Map<String, dynamic> parameters;
  final DateTime createdAt;
  Map<String, dynamic> toJson() => {
    'id': id, 'category': category, 'name': name, 'parameters': parameters,
    'createdAt': createdAt.toIso8601String(),
  };
  factory EditOperation.fromJson(Map<String, dynamic> json) => EditOperation(
    id: json['id']?.toString() ?? '', category: json['category']?.toString() ?? 'tool',
    name: json['name']?.toString() ?? 'edit',
    parameters: Map<String, dynamic>.from(json['parameters'] as Map? ?? {}),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
  static List<EditOperation> decode(String source) => (jsonDecode(source) as List)
    .map((e) => EditOperation.fromJson(Map<String, dynamic>.from(e as Map))).toList();
}
