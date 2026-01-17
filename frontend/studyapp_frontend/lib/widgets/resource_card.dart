import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../models/resource_model.dart';
import '../services/file_viewer_service.dart';

class ResourceCard extends StatelessWidget {
  final Resource resource;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSummarize;
  final VoidCallback onGenerateQuiz;
  final VoidCallback onExtractConcepts;
  final bool isLoadingSummary;
  final bool isLoadingQuiz;
  final bool isLoadingConcepts;
  final bool hasSummary;
  final bool hasQuiz;
  final bool hasConcepts;

  const ResourceCard({
    super.key,
    required this.resource,
    required this.onEdit,
    required this.onDelete,
    required this.onSummarize,
    required this.onGenerateQuiz,
    required this.onExtractConcepts,
    this.isLoadingSummary = false,
    this.isLoadingQuiz = false,
    this.isLoadingConcepts = false,
    this.hasSummary = false,
    this.hasQuiz = false,
    this.hasConcepts = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        // Safety check
        if (resource.fileUrl == null || resource.fileUrl!.isEmpty) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('File not available')));
          return;
        }

        FileViewerService.openFile(resource: resource, context: context);
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Resource Header
              Row(
                children: [
                  HugeIcon(
                    icon: resource.type.icon,
                    color: resource.type.color,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resource.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${resource.type.displayName}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'summary':
                          onSummarize();
                          break;
                        case 'quiz':
                          onGenerateQuiz();
                          break;
                        case 'concepts':
                          onExtractConcepts();
                          break;
                        case 'edit':
                          onEdit();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'summary',
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedBrain01,
                              size: 18,
                              color: hasSummary ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'AI Summary${hasSummary ? ' ✓' : ''}',
                              style: TextStyle(
                                color: hasSummary ? Colors.green : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'quiz',
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedCheckmarkSquare01,
                              size: 18,
                              color: hasQuiz ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Generate Quiz${hasQuiz ? ' ✓' : ''}',
                              style: TextStyle(
                                color: hasQuiz ? Colors.green : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'concepts',
                        child: Row(
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedKey01,
                              size: 18,
                              color: hasConcepts ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Key Concepts${hasConcepts ? ' ✓' : ''}',
                              style: TextStyle(
                                color: hasConcepts ? Colors.green : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const HugeIcon(
                              icon: HugeIcons.strokeRoundedEdit01,
                              size: 18,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 8),
                            const Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const HugeIcon(
                              icon: HugeIcons.strokeRoundedDelete01,
                              size: 18,
                              color: Colors.red,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // AI Action Buttons
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildAIButton(
                      icon: HugeIcons.strokeRoundedBrain01,
                      label: 'Summary',
                      isLoading: isLoadingSummary,
                      isCompleted: hasSummary,
                      onPressed: onSummarize,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildAIButton(
                      icon: HugeIcons.strokeRoundedCheckmarkSquare01,
                      label: 'Quiz',
                      isLoading: isLoadingQuiz,
                      isCompleted: hasQuiz,
                      onPressed: onGenerateQuiz,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildAIButton(
                      icon: HugeIcons.strokeRoundedKey01,
                      label: 'Concepts',
                      isLoading: isLoadingConcepts,
                      isCompleted: hasConcepts,
                      onPressed: onExtractConcepts,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAIButton({
    required IconData icon,
    required String label,
    required bool isLoading,
    required bool isCompleted,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : HugeIcon(
              icon: icon,
              size: 16,
              color: isCompleted ? Colors.green.shade700 : Colors.black87,
            ),
      label: Text(
        isLoading ? '...' : label,
        style: TextStyle(color: isCompleted ? Colors.green : null),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        side: BorderSide(color: isCompleted ? Colors.green : Colors.grey[300]!),
      ),
    );
  }
}
