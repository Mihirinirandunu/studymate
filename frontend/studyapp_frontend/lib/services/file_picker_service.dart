import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:mime_type/mime_type.dart';
import '../models/resource_model.dart';

class FilePickerService {
  static Future<FilePickerResult?> pickFile(ResourceType type) async {
    final FileType fileType = _getFileType(type);

    try {
      return await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _getAllowedExtensions(type),
      );
    } catch (e) {
      return null;
    }
  }

  static FileType _getFileType(ResourceType type) {
    switch (type) {
      case ResourceType.photo:
        return FileType.image;
      case ResourceType.video:
        return FileType.video;
      case ResourceType.audio:
        return FileType.audio;
      case ResourceType.doc:
      default:
        return FileType.custom;
    }
  }

  static List<String> _getAllowedExtensions(ResourceType type) {
    switch (type) {
      case ResourceType.doc:
        return ['pdf', 'doc', 'docx', 'txt'];
      case ResourceType.video:
        return ['mp4', 'mov', 'avi'];
      case ResourceType.audio:
        return ['mp3', 'wav', 'm4a'];
      case ResourceType.photo:
        return ['jpg', 'jpeg', 'png', 'gif'];
      default:
        return [];
    }
  }

  static String getFileTypeFromMime(String mimeType) {
    if (mimeType.contains('pdf')) return 'doc';
    if (mimeType.contains('word')) return 'doc';
    if (mimeType.contains('video')) return 'video';
    if (mimeType.contains('audio')) return 'audio';
    if (mimeType.contains('image')) return 'photo';
    return 'doc';
  }
}
