import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../models/resource_model.dart';
import '../services/file_viewer_service.dart';

class ResourceCard extends StatelessWidget {
  final Resource resource;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool showAiOptions;

  const ResourceCard({
    Key? key,
    required this.resource,
    required this.onEdit,
    required this.onDelete,
    this.showAiOptions = false,
  }) : super(key: key);

  Future<void> _openFile(BuildContext context) async {
    await FileViewerService.openFile(resource: resource, context: context);
  }

  // For future AI features
  void _showAiOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.summarize),
            title: const Text('AI Summary'),
            onTap: () {
              Navigator.pop(context);
              // TODO: Call AI summarizer
              _generateSummary(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome),
            title: const Text('AI Tags'),
            onTap: () {
              Navigator.pop(context);
              // TODO: Call AI tagger
              _generateTags(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat),
            title: const Text('Ask AI Tutor'),
            onTap: () {
              Navigator.pop(context);
              // TODO: Open RAG chatbot with this resource
              _openAiChat(context);
            },
          ),
        ],
      ),
    );
  }

  void _generateSummary(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI Summary feature coming soon!')),
    );
  }

  void _generateTags(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI Tagging feature coming soon!')),
    );
  }

  void _openAiChat(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI Tutor feature coming soon!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () => _openFile(context),
        onLongPress: showAiOptions ? () => _showAiOptions(context) : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  HugeIcon(
                    icon: resource.type.icon,
                    color: resource.type.color,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      resource.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (showAiOptions) ...[
                    IconButton(
                      icon: const Icon(Icons.auto_awesome, size: 20),
                      onPressed: () => _showAiOptions(context),
                      tooltip: 'AI Options',
                    ),
                  ],
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedEdit01,
                              color: Colors.black,
                            ),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                        onTap: onEdit,
                      ),
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedDelete01,
                              color: Colors.red,
                            ),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                        onTap: onDelete,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Added: ${_formatDate(resource.createdAt)}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              if (resource.fileName != null &&
                  resource.fileName!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'File: ${resource.fileName}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                if (resource.fileSize != null) ...[
                  Text(
                    'Size: ${_formatFileSize(resource.fileSize!)}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Tap to view',
                      style: TextStyle(
                        color: Colors.blue[600],
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    if (showAiOptions) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Long press for AI',
                        style: TextStyle(
                          color: Colors.purple[600],
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(2)} MB';
  }
}
