import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/resource_model.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ResourceViewerScreen extends StatefulWidget {
  final Resource resource;

  const ResourceViewerScreen({super.key, required this.resource});

  @override
  State<ResourceViewerScreen> createState() => _ResourceViewerScreenState();
}

class _ResourceViewerScreenState extends State<ResourceViewerScreen> {
  String? localPath;
  VideoPlayerController? _videoController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _prepareResource();
  }

  Future<void> _prepareResource() async {
    if (widget.resource.type == ResourceType.photo) return;

    final response = await http.get(Uri.parse(widget.resource.fileUrl!));
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${widget.resource.fileName}');
    await file.writeAsBytes(response.bodyBytes);

    setState(() => localPath = file.path);

    if (widget.resource.type == ResourceType.video) {
      _videoController = VideoPlayerController.file(file)
        ..initialize().then((_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.resource.name)),
      body: _buildViewer(),
    );
  }

  Widget _buildViewer() {
    switch (widget.resource.type) {
      case ResourceType.photo:
        return Image.network(widget.resource.fileUrl!, fit: BoxFit.contain);

      case ResourceType.doc:
        if (localPath == null)
          return const Center(child: CircularProgressIndicator());
        return PDFView(filePath: localPath);

      case ResourceType.video:
        if (_videoController == null ||
            !_videoController!.value.isInitialized) {
          return const Center(child: CircularProgressIndicator());
        }
        return Center(
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
        );

      case ResourceType.audio:
        return Center(
          child: ElevatedButton(
            onPressed: () async {
              await _audioPlayer.play(UrlSource(widget.resource.fileUrl!));
            },
            child: const Text('▶ Play Audio'),
          ),
        );
    }
  }
}
