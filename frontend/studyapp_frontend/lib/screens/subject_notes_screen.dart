import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../models/resource_model.dart';
import '../services/resource_service.dart';
import '../widgets/resource_card.dart';

class SubjectNotesScreen extends StatefulWidget {
  final String subjectId;
  final String subjectName;

  const SubjectNotesScreen({
    Key? key,
    required this.subjectId,
    required this.subjectName,
  }) : super(key: key);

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

  @override
  void initState() {
    super.initState();
    _loadResources();
    _checkConnectivity();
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
                            return ResourceCard(
                              resource: resource,
                              onEdit: () => _showAddEditResourceDialog(
                                resource: resource,
                              ),
                              onDelete: () =>
                                  _showDeleteConfirmationDialog(resource),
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

class AddEditResourceDialog extends StatefulWidget {
  final Resource? resource;
  final String subjectId;
  final VoidCallback onSaved;

  const AddEditResourceDialog({
    Key? key,
    this.resource,
    required this.subjectId,
    required this.onSaved,
  }) : super(key: key);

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
        withData: true, // This should load bytes
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        print('🔴 DEBUG: File details:');
        print('🔴 DEBUG: - Name: ${file.name}');
        print('🔴 DEBUG: - Size: ${file.size}');
        print('🔴 DEBUG: - Path: ${file.path}');
        print(
          '🔴 DEBUG: - Bytes: ${file.bytes != null ? "Available (${file.bytes!.length} bytes)" : "NULL"}',
        );
        print('🔴 DEBUG: - Extension: ${file.extension}');

        if (file.bytes == null && file.path == null) {
          print('🔴 DEBUG: WARNING: Both bytes and path are null!');
        }

        setState(() {
          _selectedFile = file;
        });
      } else {
        print('🔴 DEBUG: No file selected');
      }
    } catch (e) {
      print('🔴 DEBUG: File picker error: $e');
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

      // For new resources, file is required
      if (widget.resource == null && _selectedFile == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Please select a file')));
        return;
      }

      setState(() => _isUploading = true);

      try {
        Resource savedResource;
        if (widget.resource == null) {
          print('🔴 DEBUG: Uploading new resource...');
          // Upload new resource with file
          savedResource = await ResourceService.uploadResource(
            name: _name,
            type: _type,
            subjectId: widget.subjectId,
            file: _selectedFile!,
          );
        } else {
          print('🔴 DEBUG: Updating existing resource...');

          final resource = Resource(
            id: widget.resource!.id,
            name: _name,
            type: _type,
            createdAt: widget.resource!.createdAt,
            subjectId: widget.subjectId,
          );
          savedResource = await ResourceService.updateResource(resource);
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
        print('🔴 DEBUG: Save resource error: $e');

        // Show detailed error message
        String errorMessage = 'Failed to save resource';
        if (e.toString().contains('timed out')) {
          errorMessage =
              'Connection timed out. Please check your internet connection.';
        } else if (e.toString().contains('SocketException') ||
            e.toString().contains('No internet')) {
          errorMessage =
              'No internet connection. Please check your WiFi and try again.';
        } else if (e.toString().contains('Authentication')) {
          errorMessage = 'Authentication failed. Please login again.';
        } else if (e.toString().contains('File too large')) {
          errorMessage = 'File is too large. Please select a smaller file.';
        } else {
          errorMessage = 'Error: $e';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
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
                value: _type,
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
                  icon: HugeIcon(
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
