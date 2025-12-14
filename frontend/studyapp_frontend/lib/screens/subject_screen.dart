import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:studyapp_frontend/models/subject_model.dart';
import 'package:studyapp_frontend/screens/planner_screen.dart';
import 'package:studyapp_frontend/screens/subject_notes_screen.dart';
import 'package:studyapp_frontend/services/api_service.dart';
import 'package:studyapp_frontend/screens/login_screen.dart';
import 'package:studyapp_frontend/services/storage_service.dart';
import 'package:studyapp_frontend/screens/tasks_screen.dart';
import 'package:studyapp_frontend/screens/groups_screen.dart';
import 'package:studyapp_frontend/screens/profile_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final ApiService apiService = ApiService();
  late Future<List<Subject>> _subjectsFuture;
  final TextEditingController _searchController = TextEditingController();

  // Bottom navigation state
  int _currentIndex = 0;
  String _sortOrder = 'newest'; // 'newest' or 'oldest'
  List<Subject> _filteredSubjects = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ApiService.debugToken();
      _refreshSubjects();
    });

    setState(() {
      _subjectsFuture = ApiService.getSubjects()
          .then((subjects) {
            _filteredSubjects = _sortSubjects(subjects);
            return subjects;
          })
          .catchError((error) {
            print('🔥 ERROR loading subjects: $error');

            // If token is invalid, clear it and redirect to login
            if (error.toString().contains('Token') ||
                error.toString().contains('401') ||
                error.toString().contains('Unauthorized')) {
              // Clear invalid token
              StorageService.deleteToken().then((_) {
                if (mounted) {
                  // Navigate to login screen
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => LoginScreen()),
                    (route) => false,
                  );
                }
              });
            }
            throw error;
          });
    });
  }

  void _refreshSubjects() {
    setState(() {
      _subjectsFuture = ApiService.getSubjects();
    });
  }

  void _showAddSubjectDialog() {
    final TextEditingController subjectNameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('New Subject'),
          content: TextField(
            controller: subjectNameController,
            decoration: const InputDecoration(hintText: "Subject Name"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (subjectNameController.text.isNotEmpty) {
                  try {
                    await ApiService.createSubject(subjectNameController.text);
                    Navigator.pop(context);
                    _refreshSubjects();
                  } catch (e) {
                    // Show error
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  // Delete subject function
  void _deleteSubject(String subjectId, String subjectName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject'),
        content: Text('Are you sure you want to delete "$subjectName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close confirmation dialog
              try {
                await ApiService.deleteSubject(subjectId);

                _refreshSubjects();

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('"$subjectName" deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete subject: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectsContent() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: const Color.fromARGB(255, 60, 145, 249),
          expandedHeight: 150.0,
          floating: false,
          pinned: true,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsets.only(left: 24, bottom: 90),
            title: const Text(
              'My Subjects',
              style: TextStyle(
                color: Color.fromARGB(255, 251, 250, 250),
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            background: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: _buildSearchAndFilter(),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FutureBuilder<List<Subject>>(
              future: _subjectsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No subjects found. Tap + to add one!'),
                  );
                }

                // Use filtered subjects if searching/sorting, otherwise use all subjects
                final subjectsToShow = _isSearching || _sortOrder != 'newest'
                    ? _filteredSubjects
                    : _sortSubjects(snapshot.data!);

                if (subjectsToShow.isEmpty && _isSearching) {
                  return const Center(
                    child: Text('No subjects found matching your search.'),
                  );
                }

                return ListView.builder(
                  itemCount: subjectsToShow.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    Subject subject = subjectsToShow[index];
                    return _buildSubjectCard(subject);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              _filterSubjects(value);
            },
            decoration: InputDecoration(
              hintText: 'search for subject',
              prefixIcon: HugeIcon(
                icon: HugeIcons.strokeRoundedSearch01,
                size: 20,
                color: Colors.grey,
              ),

              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        const SizedBox(width: 10),

        PopupMenuButton<String>(
          onSelected: (value) {
            _handleSortSelection(value);
          },
          itemBuilder: (BuildContext context) => [
            const PopupMenuItem(
              value: 'newest',
              child: Row(
                children: [
                  Icon(Icons.arrow_downward, size: 20),
                  SizedBox(width: 8),
                  Text('Newest First'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'oldest',
              child: Row(
                children: [
                  Icon(Icons.arrow_upward, size: 20),
                  SizedBox(width: 8),
                  Text('Oldest First'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'name_asc',
              child: Row(
                children: [
                  Icon(Icons.sort_by_alpha, size: 20),
                  SizedBox(width: 8),
                  Text('A to Z'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'name_desc',
              child: Row(
                children: [
                  Icon(Icons.sort_by_alpha, size: 20),
                  SizedBox(width: 8),
                  Text('Z to A'),
                ],
              ),
            ),
          ],
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedFilter, // Filter icon
            size: 20,
            color: Colors.grey,
          ),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectCard(Subject subject) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      color: Color.fromARGB(255, 180, 190, 237).withOpacity(0.5),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color.fromARGB(
            255,
            188,
            198,
            243,
          ).withOpacity(0.5),
          child: HugeIcon(
            icon: HugeIcons.strokeRoundedBookOpen01,
            size: 20,
            color: Colors.black54,
          ),
        ),
        title: Text(
          subject.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          '${subject.resourceCount} resources',
          style: const TextStyle(color: Colors.black54),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Delete icon button
            IconButton(
              onPressed: () => _deleteSubject(subject.id, subject.name),
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedDelete01,
                size: 20,
                color: Colors.red,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: 'Delete subject',
            ),
            const SizedBox(width: 8),
            // Arrow icon
            HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              size: 16,
              color: Colors.black54,
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SubjectNotesScreen(
                subjectId: subject.id,
                subjectName: subject.name,
              ),
            ),
          ).then((_) => _refreshSubjects());
        },
      ),
    );
  }

  void _handleSortSelection(String sortType) {
    setState(() {
      _sortOrder = sortType;
      _applySortAndFilter();
    });
  }

  void _filterSubjects(String searchText) {
    setState(() {
      _isSearching = searchText.isNotEmpty;
      _applySortAndFilter(searchText: searchText);
    });
  }

  void _applySortAndFilter({String searchText = ''}) {
    if (!_isSearching && searchText.isEmpty) {
      // If not searching, just apply sort to all subjects
      _subjectsFuture.then((subjects) {
        setState(() {
          _filteredSubjects = _sortSubjects(subjects);
        });
      });
      return;
    }

    // Apply search filter and sort
    _subjectsFuture.then((subjects) {
      final filtered = subjects.where((subject) {
        return subject.name.toLowerCase().contains(searchText.toLowerCase());
      }).toList();

      setState(() {
        _filteredSubjects = _sortSubjects(filtered);
      });
    });
  }

  List<Subject> _sortSubjects(List<Subject> subjects) {
    switch (_sortOrder) {
      case 'newest':
        subjects.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        subjects.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'name_asc':
        subjects.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'name_desc':
        subjects.sort((a, b) => b.name.compareTo(a.name));
        break;
    }
    return subjects;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      // Show different content based on bottom nav index
      body: _currentIndex == 0 ? _buildSubjectsContent() : _getOtherScreen(),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
              onPressed: _showAddSubjectDialog,
              tooltip: 'Add Subject',
              backgroundColor: const Color(0xFFD6DDF8),
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedPlusSign,
                color: Colors.black87,
              ),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color.fromARGB(255, 116, 138, 250),
        selectedItemColor: const Color.fromARGB(255, 195, 240, 247),
        unselectedItemColor: const Color.fromARGB(255, 117, 187, 252),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        items: const [
          BottomNavigationBarItem(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedBook01,
              color: Colors.white,
            ),
            label: 'Resources',
          ),
          BottomNavigationBarItem(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedNote02,
              color: Colors.white,
            ),
            label: 'Plans',
          ),
          BottomNavigationBarItem(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedCalendar01,
              color: Colors.white,
            ),
            label: 'Time Table',
          ),
          BottomNavigationBarItem(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedUserGroup,
              color: Colors.white,
            ),
            label: 'Groups',
          ),
          BottomNavigationBarItem(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedAiUser,
              color: Colors.white,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // Helper method to get other screens
  Widget _getOtherScreen() {
    switch (_currentIndex) {
      case 1:
        return PlannerScreen();
      case 2:
        return TasksScreen();
      case 3:
        return const GroupsScreen();
      case 4:
        return const ProfileScreen();
      default:
        return _buildSubjectsContent();
    }
  }
}
