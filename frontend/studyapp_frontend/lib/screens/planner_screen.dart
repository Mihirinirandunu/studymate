import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:studyapp_frontend/screens/activity_screen.dart';
import 'package:studyapp_frontend/screens/minimal_timer.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  _PlannerScreenState createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Planner'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Top Navigation Tabs
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [_buildTab('Study Timer', 0), _buildTab('Activity', 1)],
            ),
          ),

          // Content Area
          Expanded(
            child: _currentIndex == 0
                ? _buildStudyTimerTab()
                : _buildActivityTab(),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String title, int index) {
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentIndex = index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: _currentIndex == index
                    ? Colors.blue[700]!
                    : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: _currentIndex == index
                    ? Colors.blue[700]!
                    : Colors.grey[600],
                fontWeight: _currentIndex == index
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStudyTimerTab() {
    print("🔄 Study Timer Tab called!");
    return Column(children: [WorkingTimerV3()]);
  }

  Widget _buildActivityTab() {
    print("🔄 Activity Tab called!");
    return ActivityScreen();
  }
}
