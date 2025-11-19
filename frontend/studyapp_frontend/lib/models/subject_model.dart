import 'dart:convert';

List<Subject> subjectFromJson(String str) =>
    List<Subject>.from(json.decode(str).map((x) => Subject.fromJson(x)));

class Subject {
  final String id;
  final String name;
  final DateTime createdAt;
  // This isn't in the backend model yet, but we'll add it for the UI
  // In a real app, you'd calculate this or store it in the DB.
  final int resourceCount;

  Subject({
    required this.id,
    required this.name,
    required this.createdAt,
    this.resourceCount = 0, // Default to 0 for now
  });

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
    id: json["_id"],
    name: json["name"],
    createdAt: DateTime.parse(json["createdAt"]),
    // We'll just fake the resource count for now
    // A better way is to have the API return this count.
    resourceCount: (json["name"].length % 3), // Just for visual demo
  );
}
