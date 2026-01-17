import 'dart:convert';

import 'package:flutter/material.dart';

class Resource {
  final String id;
  final String name;
  final ResourceType type;
  final DateTime createdAt;
  final String subjectId;

  // Make file fields optional
  final String? userId;
  final String? fileName;
  final int? fileSize;
  final String? fileUrl;
  final String? mimeType;

  Resource({
    required this.id,
    required this.name,
    required this.type,
    required this.createdAt,
    required this.subjectId,
    // Make these optional
    this.userId,
    this.fileName,
    this.fileSize,
    this.fileUrl,
    this.mimeType,
  });

  factory Resource.fromJson(Map<String, dynamic> json) {
    // Helper to extract string from MongoDB ObjectId
    String extractId(dynamic id) {
      if (id == null) return '';

      if (id is String) {
        return id;
      }
      // Handle MongoDB ObjectId object like {'$oid': '...'}
      else if (id is Map<String, dynamic>) {
        if (id.containsKey('\$oid')) {
          return id['\$oid'].toString();
        } else if (id.containsKey('_id')) {
          return extractId(id['_id']); // Recursively extract
        } else if (id.containsKey('id')) {
          return id['id'].toString();
        }
      }
      return id.toString();
    }

    // Helper to extract any MongoDB object
    dynamic extractMongoValue(dynamic value) {
      if (value == null) return null;

      if (value is Map<String, dynamic>) {
        // Check if it's a MongoDB ObjectId
        if (value.containsKey('\$oid')) {
          return value['\$oid'].toString();
        }
        // Check if it's a MongoDB Date
        else if (value.containsKey('\$date')) {
          final dateValue = value['\$date'];
          if (dateValue is String) {
            return DateTime.tryParse(dateValue) ?? DateTime.now();
          } else if (dateValue is int) {
            return DateTime.fromMillisecondsSinceEpoch(dateValue);
          }
        }
      }
      return value;
    }

    DateTime parseCreatedAt(dynamic date) {
      try {
        final extracted = extractMongoValue(date);

        if (extracted is String) {
          return DateTime.parse(extracted);
        } else if (extracted is int) {
          return DateTime.fromMillisecondsSinceEpoch(extracted);
        } else if (extracted is DateTime) {
          return extracted;
        } else {
          return DateTime.now();
        }
      } catch (e) {
        print('⚠️ Error parsing createdAt: $e, value: $date');
        return DateTime.now();
      }
    }

    ResourceType parseType(dynamic type) {
      try {
        if (type is String) {
          return ResourceType.values.firstWhere(
            (e) => e.toString().split('.').last == type,
            orElse: () => ResourceType.doc,
          );
        }
        return ResourceType.doc;
      } catch (e) {
        return ResourceType.doc;
      }
    }

    return Resource(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled',
      type: parseType(json['type']),
      createdAt: parseCreatedAt(json['createdAt']),
      subjectId: json['subjectId']?.toString() ?? '',
      // File fields - handle null cases with safe access
      userId: json['userId']?.toString(),
      fileName: json['fileName']?.toString(),
      fileSize: json['fileSize'] is int
          ? json['fileSize']
          : (json['fileSize'] is String
                ? int.tryParse(json['fileSize'])
                : null),
      fileUrl: json['fileUrl']?.toString(),
      mimeType: json['mimeType']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) '_id': id,
      'name': name,
      'type': type.toString().split('.').last,
      'subjectId': subjectId,
      if (userId != null) 'userId': userId,
      if (fileName != null) 'fileName': fileName,
      if (fileSize != null) 'fileSize': fileSize,
      if (fileUrl != null) 'fileUrl': fileUrl,
      if (mimeType != null) 'mimeType': mimeType,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // Helper method to create a copy with updated fields
  Resource copyWith({
    String? id,
    String? name,
    ResourceType? type,
    DateTime? createdAt,
    String? subjectId,
    String? userId,
    String? fileName,
    int? fileSize,
    String? fileUrl,
    String? mimeType,
  }) {
    return Resource(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      subjectId: subjectId ?? this.subjectId,
      userId: userId ?? this.userId,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      fileUrl: fileUrl ?? this.fileUrl,
      mimeType: mimeType ?? this.mimeType,
    );
  }

  // Helper to check if this is a valid resource
  bool get isValid => name.isNotEmpty && subjectId.isNotEmpty;

  // Helper to get file size in human readable format
  String get fileSizeFormatted {
    if (fileSize == null) return 'Unknown size';

    const units = ['B', 'KB', 'MB', 'GB'];
    double size = fileSize!.toDouble();
    int unitIndex = 0;

    while (size > 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }

    return '${size.toStringAsFixed(1)} ${units[unitIndex]}';
  }

  // Helper to check if resource has file data
  bool get hasFileData => fileName != null && fileName!.isNotEmpty;
}

enum ResourceType { doc, video, audio, photo }

extension ResourceTypeExtension on ResourceType {
  String get displayName {
    switch (this) {
      case ResourceType.doc:
        return 'Document';
      case ResourceType.video:
        return 'Video';
      case ResourceType.audio:
        return 'Audio';
      case ResourceType.photo:
        return 'Photo';
    }
  }

  IconData get icon {
    switch (this) {
      case ResourceType.doc:
        return Icons.description;
      case ResourceType.video:
        return Icons.video_library;
      case ResourceType.audio:
        return Icons.audiotrack;
      case ResourceType.photo:
        return Icons.photo;
    }
  }

  Color get color {
    switch (this) {
      case ResourceType.doc:
        return Colors.blue;
      case ResourceType.video:
        return Colors.red;
      case ResourceType.audio:
        return Colors.green;
      case ResourceType.photo:
        return Colors.orange;
    }
  }

  // Get allowed file extensions for this type
  List<String> get allowedExtensions {
    switch (this) {
      case ResourceType.doc:
        return ['pdf', 'doc', 'docx', 'txt'];
      case ResourceType.video:
        return ['mp4', 'mov', 'avi', 'mkv'];
      case ResourceType.audio:
        return ['mp3', 'wav', 'm4a', 'aac'];
      case ResourceType.photo:
        return ['jpg', 'jpeg', 'png', 'gif'];
    }
  }

  // Get MIME types for this resource type
  List<String> get mimeTypes {
    switch (this) {
      case ResourceType.doc:
        return [
          'application/pdf',
          'application/msword',
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          'text/plain',
        ];
      case ResourceType.video:
        return ['video/mp4', 'video/quicktime', 'video/x-msvideo'];
      case ResourceType.audio:
        return ['audio/mpeg', 'audio/wav', 'audio/mp4'];
      case ResourceType.photo:
        return ['image/jpeg', 'image/png', 'image/gif'];
    }
  }

  void testResourceParsing() async {
    print('🧪 Testing resource parsing...');

    // Simulate the backend response
    final mockResponse = '''
  [
    {
      "_id": {"\$oid": "6957828759384bbbc6ebbd00"},
      "name": "letter",
      "type": "doc",
      "subjectId": {"\$oid": "690b8c7eef747fbfba977b66"},
      "userId": {"\$oid": "690839f68723b29ca06bc9b3"},
      "fileName": "letter-1.pdf",
      "fileSize": 468984,
      "fileUrl": "/uploads/file-1767342726925-441641734.pdf",
      "mimeType": "application/octet-stream",
      "createdAt": {"\$date": "2026-01-02T08:32:07.120Z"},
      "__v": 0
    }
  ]
  ''';

    try {
      final data = json.decode(mockResponse);
      final resource = Resource.fromJson(data[0]);

      print('✅ Parsed successfully:');
      print('  ID: ${resource.id}');
      print('  Name: ${resource.name}');
      print('  Type: ${resource.type}');
      print('  Subject ID: ${resource.subjectId}');
      print('  User ID: ${resource.userId}');
      print('  File URL: ${resource.fileUrl}');
    } catch (e) {
      print('❌ Parse failed: $e');
    }
  }
}
