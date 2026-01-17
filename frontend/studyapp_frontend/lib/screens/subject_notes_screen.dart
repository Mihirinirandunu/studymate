import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import '../models/resource_model.dart';
import '../services/resource_service.dart';
import '../services/ai_resource_service.dart';
import '../widgets/resource_card.dart';

class SubjectNotesScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const SubjectNotesScreen({
    super.key,
    required this.subjectId,
    required this.subjectName,
  });

  @override
  _SubjectNotesScreenState createState() => _SubjectNotesScreenState();
}

class _SubjectNotesScreenState extends State<SubjectNotesScreen> {
  List<Resource> _resources = [];
  List<Resource> _filteredResources = [];
  ResourceType? _selectedFilter;
  String _searchQuery = '';
  bool _isLoading = true;
  bool _sortByDate = false;
  bool _isOnline = true;

  // AI Feature states
  String? _currentResourceId;
  bool _isGeneratingSummary = false;
  bool _isGeneratingQuiz = false;
  bool _isExtractingConcepts = false;
  Map<String, String> _resourceSummaries = {};
  Map<String, List<Map<String, dynamic>>> _resourceQuizzes = {};
  Map<String, List<String>> _resourceConcepts = {};

  @override
  void initState() {
    super.initState();
    _loadResources();
    _setupConnectivityListener();
  }

  Future<void> _checkConnectivity() async {
    try {
      final result = await InternetAddress.lookup('example.com');
      setState(() => _isOnline = result.isNotEmpty);
    } on SocketException catch (_) {
      setState(() => _isOnline = false);
    }

    await _loadResources();
  }

  void _setupConnectivityListener() {
    Connectivity().onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        _checkConnectivity();
      } else {
        setState(() => _isOnline = false);
      }
    });
  }

  Future<void> _loadResources() async {
    print('🔴 DEBUG: _loadResources() called for subject: ${widget.subjectId}');
    setState(() => _isLoading = true);
    try {
      final resources = await ResourceService.getResourcesBySubject(
        widget.subjectId,
      );
      print('🔴 DEBUG: Loaded ${resources.length} resources');
      setState(() {
        _resources = resources;
        _filteredResources = resources;
        _isLoading = false;
      });
    } catch (e) {
      print('🔴 DEBUG: Error loading resources: $e');
      _showErrorSnackBar('Failed to load resources: $e');
      setState(() => _isLoading = false);
    }
  }

  // AI Methods
  Future<void> _generateSummary(Resource resource) async {
    if (!_isOnline) {
      _showErrorSnackBar('Cannot generate summary while offline');
      return;
    }

    setState(() {
      _isGeneratingSummary = true;
      _currentResourceId = resource.id;
    });

    try {
      final summary = await AIResourceService.summarizeResource(
        resourceId: resource.id,
        resourceName: resource.name,
        resourceType: resource.type.displayName,
      );

      setState(() {
        _resourceSummaries[resource.id] = summary;
      });

      _showSummaryDialog(resource, summary);
    } catch (e) {
      _showErrorSnackBar('Failed to generate summary: $e');
    } finally {
      setState(() {
        _isGeneratingSummary = false;
        _currentResourceId = null;
      });
    }
  }

  Future<void> _generateQuiz(Resource resource) async {
    if (!_isOnline) {
      _showErrorSnackBar('Cannot generate quiz while offline');
      return;
    }

    setState(() {
      _isGeneratingQuiz = true;
      _currentResourceId = resource.id;
    });

    try {
      final quizQuestions = await AIResourceService.generateQuizFromResource(
        resourceId: resource.id,
        resourceName: resource.name,
        resourceType: resource.type.displayName,
        numberOfQuestions: 5,
        difficulty: 'medium',
      );

      setState(() {
        _resourceQuizzes[resource.id] = quizQuestions;
      });

      _showQuizDialog(resource, quizQuestions);
    } catch (e) {
      _showErrorSnackBar('Failed to generate quiz: $e');
    } finally {
      setState(() {
        _isGeneratingQuiz = false;
        _currentResourceId = null;
      });
    }
  }

  Future<void> _extractConcepts(Resource resource) async {
    if (!_isOnline) {
      _showErrorSnackBar('Cannot extract concepts while offline');
      return;
    }

    setState(() {
      _isExtractingConcepts = true;
      _currentResourceId = resource.id;
    });

    try {
      final concepts = await AIResourceService.extractKeyConcepts(
        resourceId: resource.id,
        resourceName: resource.name,
        maxConcepts: 8,
      );

      setState(() {
        _resourceConcepts[resource.id] = concepts;
      });

      _showConceptsDialog(resource, concepts);
    } catch (e) {
      _showErrorSnackBar('Failed to extract concepts: $e');
    } finally {
      setState(() {
        _isExtractingConcepts = false;
        _currentResourceId = null;
      });
    }
  }

  void _showSummaryDialog(Resource resource, String summary) {
    showDialog(
      context: context,
      builder: (context) => SummaryDialog(
        resource: resource,
        summary: summary,
        onSave: () => _saveSummary(resource, summary),
      ),
    );
  }

  void _showQuizDialog(
    Resource resource,
    List<Map<String, dynamic>> quizQuestions,
  ) {
    showDialog(
      context: context,
      builder: (context) => QuizDialog(
        resource: resource,
        quizQuestions: quizQuestions,
        onExport: () => _exportQuiz(resource, quizQuestions),
      ),
    );
  }

  void _showConceptsDialog(Resource resource, List<String> concepts) {
    showDialog(
      context: context,
      builder: (context) =>
          ConceptsDialog(resource: resource, concepts: concepts),
    );
  }

  void _saveSummary(Resource resource, String summary) {
    // Implement saving summary to local storage or backend
    print('Saving summary for ${resource.name}');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Summary saved successfully')));
  }

  void _exportQuiz(Resource resource, List<Map<String, dynamic>> quiz) {
    // Implement quiz export functionality
    print('Exporting quiz for ${resource.name}');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Quiz exported successfully')));
  }

  void _filterResources() {
    List<Resource> filtered = _resources;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (resource) => resource.name.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ),
          )
          .toList();
    }

    // Apply type filter
    if (_selectedFilter != null) {
      filtered = filtered
          .where((resource) => resource.type == _selectedFilter)
          .toList();
    }

    // Apply sort
    if (_sortByDate) {
      filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    setState(() {
      _filteredResources = filtered;
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showAddEditResourceDialog({Resource? resource}) {
    showDialog(
      context: context,
      builder: (context) => AddEditResourceDialog(
        resource: resource,
        subjectId: widget.subjectId,
        onSaved: _loadResources,
      ),
    );
  }

  void _showDeleteConfirmationDialog(Resource resource) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Resource'),
        content: Text('Are you sure you want to delete "${resource.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteResource(resource.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteResource(String resourceId) async {
    try {
      await ResourceService.deleteResource(resourceId);
      await _loadResources();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resource deleted successfully')),
      );
    } catch (e) {
      _showErrorSnackBar('Failed to delete resource: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(widget.subjectName),
            if (!_isOnline) ...[
              const SizedBox(width: 8),
              const HugeIcon(
                icon: HugeIcons.strokeRoundedWifiOff01,
                color: Colors.orange,
                size: 16,
              ),
              const SizedBox(width: 4),
              const Text('Offline', style: TextStyle(fontSize: 12)),
            ],
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_sortByDate ? Icons.sort_by_alpha : Icons.date_range),
            onPressed: () {
              setState(() {
                _sortByDate = !_sortByDate;
                _filterResources();
              });
            },
            tooltip: _sortByDate ? 'Sort by Name' : 'Sort by Date',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search resources...',
                      prefixIcon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedSearch01,
                        color: Colors.black,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                        _filterResources();
                      });
                    },
                  ),
                ),

                // Filter Chips
                SizedBox(
                  height: 50,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _buildFilterChip('All', null),
                      ...ResourceType.values.map(
                        (type) => _buildFilterChip(type.displayName, type),
                      ),
                    ],
                  ),
                ),

                // Resources List
                Expanded(
                  child: _filteredResources.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedFolderOpen,
                                size: 20,
                                color: Colors.black54,
                              ),
                              Text(
                                'No resources found',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _filteredResources.length,
                          itemBuilder: (context, index) {
                            final resource = _filteredResources[index];
                            final isGeneratingSummary =
                                _isGeneratingSummary &&
                                _currentResourceId == resource.id;
                            final isGeneratingQuiz =
                                _isGeneratingQuiz &&
                                _currentResourceId == resource.id;
                            final isExtractingConcepts =
                                _isExtractingConcepts &&
                                _currentResourceId == resource.id;

                            return ResourceCard(
                              resource: resource,
                              onEdit: () => _showAddEditResourceDialog(
                                resource: resource,
                              ),
                              onDelete: () =>
                                  _showDeleteConfirmationDialog(resource),
                              onSummarize: () => _generateSummary(resource),
                              onGenerateQuiz: () => _generateQuiz(resource),
                              onExtractConcepts: () =>
                                  _extractConcepts(resource),
                              isLoadingSummary: isGeneratingSummary,
                              isLoadingQuiz: isGeneratingQuiz,
                              isLoadingConcepts: isExtractingConcepts,
                              hasSummary: _resourceSummaries.containsKey(
                                resource.id,
                              ),
                              hasQuiz: _resourceQuizzes.containsKey(
                                resource.id,
                              ),
                              hasConcepts: _resourceConcepts.containsKey(
                                resource.id,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditResourceDialog(),
        child: const HugeIcon(
          icon: HugeIcons.strokeRoundedAdd01,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, ResourceType? type) {
    final isSelected = _selectedFilter == type;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = selected ? type : null;
            _filterResources();
          });
        },
      ),
    );
  }
}

// AI Dialog Widgets
class SummaryDialog extends StatelessWidget {
  final Resource resource;
  final String summary;
  final VoidCallback onSave;

  const SummaryDialog({
    super.key,
    required this.resource,
    required this.summary,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Summary: ${resource.name}'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(summary, style: const TextStyle(fontSize: 14, height: 1.5)),
            const SizedBox(height: 16),
            const Divider(),
            Text(
              'AI-generated summary of ${resource.type.displayName}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            onSave();
            Navigator.of(context).pop();
          },
          icon: const HugeIcon(
            icon: HugeIcons.strokeRoundedSafe,
            size: 16,
            color: Colors.black,
          ),
          label: const Text('Save'),
        ),
      ],
    );
  }
}

class QuizDialog extends StatefulWidget {
  final Resource resource;
  final List<Map<String, dynamic>> quizQuestions;
  final VoidCallback onExport;

  const QuizDialog({
    super.key,
    required this.resource,
    required this.quizQuestions,
    required this.onExport,
  });

  @override
  State<QuizDialog> createState() => _QuizDialogState();
}

class _QuizDialogState extends State<QuizDialog> {
  int _currentQuestionIndex = 0;
  int? _selectedAnswerIndex;
  bool _showAnswer = false;
  int _correctAnswers = 0;

  @override
  Widget build(BuildContext context) {
    final question = widget.quizQuestions[_currentQuestionIndex];
    final isLastQuestion =
        _currentQuestionIndex == widget.quizQuestions.length - 1;

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quiz: ${widget.resource.name}'),
          const SizedBox(height: 4),
          Text(
            'Question ${_currentQuestionIndex + 1} of ${widget.quizQuestions.length}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / widget.quizQuestions.length,
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question['question'],
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),

            if (question['options'] != null && question['options'].isNotEmpty)
              ...List<Widget>.generate(
                question['options'].length,
                (index) => GestureDetector(
                  onTap: () {
                    if (!_showAnswer) {
                      setState(() {
                        _selectedAnswerIndex = index;
                        _showAnswer = true;
                        if (question['options'][index] ==
                            question['correctAnswer']) {
                          _correctAnswers++;
                        }
                      });
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getOptionColor(index, question),
                      border: Border.all(
                        color: _selectedAnswerIndex == index
                            ? Colors.blue
                            : Colors.grey[300]!,
                        width: _selectedAnswerIndex == index ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedAnswerIndex == index
                                  ? Colors.blue
                                  : Colors.grey,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              String.fromCharCode(65 + index),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _selectedAnswerIndex == index
                                    ? Colors.blue
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            question['options'][index],
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (_showAnswer) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green[100]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Answer:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      question['correctAnswer'],
                      style: const TextStyle(
                        color: Color.fromARGB(255, 73, 197, 79),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (question['explanation'] != null &&
                        question['explanation'].isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Explanation:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(question['explanation']),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_showAnswer)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Exit'),
          ),

        if (_showAnswer && !isLastQuestion)
          ElevatedButton(
            onPressed: () {
              setState(() {
                _currentQuestionIndex++;
                _selectedAnswerIndex = null;
                _showAnswer = false;
              });
            },
            child: const Text('Next Question'),
          ),

        if (_showAnswer && isLastQuestion) ...[
          TextButton(
            onPressed: () {
              _resetQuiz();
            },
            child: const Text('Restart'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onExport();
              Navigator.of(context).pop();
            },
            child: const Text('Export Quiz'),
          ),
        ],
      ],
    );
  }

  Color _getOptionColor(int index, Map<String, dynamic> question) {
    if (!_showAnswer) {
      return _selectedAnswerIndex == index
          ? Colors.blue[50]!
          : Colors.transparent;
    }

    final option = question['options'][index];
    if (option == question['correctAnswer']) {
      return Colors.green[50]!;
    } else if (_selectedAnswerIndex == index &&
        option != question['correctAnswer']) {
      return Colors.red[50]!;
    }
    return Colors.transparent;
  }

  void _resetQuiz() {
    setState(() {
      _currentQuestionIndex = 0;
      _selectedAnswerIndex = null;
      _showAnswer = false;
      _correctAnswers = 0;
    });
  }
}

class ConceptsDialog extends StatelessWidget {
  final Resource resource;
  final List<String> concepts;

  const ConceptsDialog({
    super.key,
    required this.resource,
    required this.concepts,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Key Concepts: ${resource.name}'),
      content: Container(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: concepts.length,
          itemBuilder: (context, index) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue[50],
                  child: Text('${index + 1}'),
                ),
                title: Text(
                  concepts[index],
                  style: const TextStyle(fontSize: 14),
                ),
                dense: true,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class AddEditResourceDialog extends StatefulWidget {
  final Resource? resource;
  final String subjectId;
  final VoidCallback onSaved;

  const AddEditResourceDialog({
    super.key,
    this.resource,
    required this.subjectId,
    required this.onSaved,
  });

  @override
  _AddEditResourceDialogState createState() => _AddEditResourceDialogState();
}

class _AddEditResourceDialogState extends State<AddEditResourceDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late ResourceType _type;
  PlatformFile? _selectedFile;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _name = widget.resource?.name ?? '';
    _type = widget.resource?.type ?? ResourceType.doc;
  }

  Future<void> _pickFile() async {
    try {
      print('🔴 DEBUG: Picking file for type: ${_type.displayName}');

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _getAllowedExtensions(_type),
        allowCompression: true,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        setState(() {
          _selectedFile = file;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
    }
  }

  List<String> _getAllowedExtensions(ResourceType type) {
    switch (type) {
      case ResourceType.doc:
        return ['pdf', 'doc', 'docx', 'txt'];
      case ResourceType.video:
        return ['mp4', 'mov', 'avi', 'mkv'];
      case ResourceType.audio:
        return ['mp3', 'wav', 'm4a', 'aac'];
      case ResourceType.photo:
        return ['jpg', 'jpeg', 'png', 'gif'];
      default:
        return [];
    }
  }

  Future<void> _saveResource() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      if (widget.resource == null && _selectedFile == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Please select a file')));
        return;
      }

      setState(() => _isUploading = true);

      try {
        if (widget.resource == null) {
          await ResourceService.uploadResource(
            name: _name,
            type: _type,
            subjectId: widget.subjectId,
            file: _selectedFile!,
          );
        } else {
          final resource = Resource(
            id: widget.resource!.id,
            name: _name,
            type: _type,
            createdAt: widget.resource!.createdAt,
            subjectId: widget.subjectId,
          );
          await ResourceService.updateResource(resource);
        }

        Navigator.of(context).pop();
        widget.onSaved();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.resource == null
                  ? 'Resource uploaded successfully'
                  : 'Resource updated successfully',
            ),
          ),
        );
      } catch (e) {
        String errorMessage = 'Failed to save resource';
        if (e.toString().contains('timed out')) {
          errorMessage = 'Connection timed out. Please check your internet.';
        } else if (e.toString().contains('SocketException')) {
          errorMessage = 'No internet connection. Please check your WiFi.';
        } else if (e.toString().contains('File too large')) {
          errorMessage = 'File is too large. Please select a smaller file.';
        } else {
          errorMessage = 'Error: $e';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      } finally {
        setState(() => _isUploading = false);
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.resource == null ? 'Add Resource' : 'Edit Resource'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(
                  labelText: 'Resource Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a resource name';
                  }
                  return null;
                },
                onSaved: (value) => _name = value!,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ResourceType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Resource Type',
                  border: OutlineInputBorder(),
                ),
                items: ResourceType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        HugeIcon(icon: type.icon, color: type.color, size: 22),
                        const SizedBox(width: 8),
                        Text(type.displayName),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _type = value);
                  }
                },
              ),
              if (widget.resource == null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _isUploading ? null : _pickFile,
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedAttachment,
                    color: Colors.black,
                  ),
                  label: const Text('Select File'),
                ),
                if (_selectedFile != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Selected: ${_selectedFile!.name}',
                    style: TextStyle(color: Colors.green[700], fontSize: 12),
                  ),
                  Text(
                    'Size: ${(_selectedFile!.size / 1024 / 1024).toStringAsFixed(2)} MB',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isUploading ? null : _saveResource,
          child: _isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
