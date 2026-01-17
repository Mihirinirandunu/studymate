import 'package:studyapp_frontend/config.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import '../models/resource_model.dart';

class FileViewerService {
  static String get _baseUrl => AppConfig.baseUrl;

  // Smart file opening based on type and future AI features
  static Future<void> openFile({
    required Resource resource,
    required BuildContext context,
    bool forAiProcessing = false,
  }) async {
    final fileUrl = resource.fileUrl!.startsWith('http')
        ? resource.fileUrl!
        : '$_baseUrl${resource.fileUrl}';

    print(
      '🔴 DEBUG: Opening file for ${forAiProcessing ? 'AI processing' : 'viewing'}',
    );
    print('🔴 DEBUG: File type: ${resource.type}, MIME: ${resource.mimeType}');

    // For AI processing - download and return file path
    if (forAiProcessing) {
      await _downloadForAiProcessing(resource, fileUrl);
      return;
    }

    // For regular viewing - choose the best viewer
    switch (resource.type) {
      case ResourceType.photo:
        await _openImage(resource, fileUrl, context);
        break;
      case ResourceType.doc:
        await _openDocument(resource, fileUrl, context);
        break;
      case ResourceType.video:
      case ResourceType.audio:
        await _openMedia(resource, fileUrl);
        break;
    }
  }

  // For AI Processing - Download file locally
  static Future<String> _downloadForAiProcessing(
    Resource resource,
    String fileUrl,
  ) async {
    // This will be used by your AI summarizer and RAG chatbot
    print('🔴 DEBUG: Downloading file for AI processing: ${resource.name}');

    // TODO: Implement file download logic for AI processing
    // Return local file path for AI services to use
    return fileUrl; // Temporary - replace with actual download logic
  }

  // Image Viewer - In-app for better UX
  static Future<void> _openImage(
    Resource resource,
    String fileUrl,
    BuildContext context,
  ) async {
    // Use in-app image viewer for photos
    _showImageDialog(context, fileUrl, resource.name);
  }

  // Document Viewer - External app for PDFs, but prepare for in-app later
  static Future<void> _openDocument(
    Resource resource,
    String fileUrl,
    BuildContext context,
  ) async {
    // For now, open in external app
    // Later, you can implement in-app PDF viewer for AI features
    if (await canLaunchUrl(Uri.parse(fileUrl))) {
      await launchUrl(Uri.parse(fileUrl), mode: LaunchMode.externalApplication);
    } else {
      _showErrorDialog(context, 'Cannot open document');
    }
  }

  // Media files - Always external app
  static Future<void> _openMedia(Resource resource, String fileUrl) async {
    if (await canLaunchUrl(Uri.parse(fileUrl))) {
      await launchUrl(Uri.parse(fileUrl), mode: LaunchMode.externalApplication);
    }
  }

  // In-app Image Dialog (for photos)
  static void _showImageDialog(
    BuildContext context,
    String imageUrl,
    String title,
  ) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          children: [
            // Image content
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.black,
              ),
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.5,
                maxScale: 3.0,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.error, color: Colors.red, size: 50),
                    );
                  },
                ),
              ),
            ),
            // Close button
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            // Title
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _showErrorDialog(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Method for AI services to get file content
  static Future<String> getFileContentForAI(Resource resource) async {
    // This will be used by your AI summarizer and RAG chatbot
    final fileUrl = '$_baseUrl${resource.fileUrl}';
    return await _downloadForAiProcessing(resource, fileUrl);
  }
}
