import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../services/study_service.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  _ActivityScreenState createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  Map<String, dynamic> _overviewData = {};
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadActivityData();
  }

  Future<void> _loadActivityData() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      final dynamic response = await StudyService.getUserOverview(
        'test-user-flutter',
      );

      if (response != null && response is Map) {
        final Map<String, dynamic> safeData = _safeConvertMap(response);
        setState(() {
          _overviewData = safeData;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'No data available';
          _isLoading = false;
          _overviewData = {};
        });
      }
    } catch (e) {
      print('Error details: $e');
      setState(() {
        _errorMessage = 'Failed to load activity data';
        _isLoading = false;
        _overviewData = {};
      });
    }
  }

  Map<String, dynamic> _safeConvertMap(dynamic data) {
    try {
      if (data is Map<String, dynamic>) {
        return data;
      } else if (data is Map) {
        return data.cast<String, dynamic>();
      }
      return {};
    } catch (e) {
      print('Error converting map: $e');
      return {};
    }
  }

  Map<String, dynamic> _getTodayData() {
    try {
      final dynamic today = _overviewData['today'];
      if (today is Map) {
        return _safeConvertMap(today);
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  Map<String, dynamic> _getWeekData() {
    try {
      final dynamic week = _overviewData['week'];
      if (week is Map) {
        return _safeConvertMap(week);
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  Map<String, dynamic> _getMonthData() {
    try {
      final dynamic month = _overviewData['month'];
      if (month is Map) {
        return _safeConvertMap(month);
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  Map<String, dynamic> _getAllTimeData() {
    try {
      final dynamic allTime = _overviewData['allTime'];
      if (allTime is Map) {
        return _safeConvertMap(allTime);
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  Widget _buildActivityContent() {
    final today = _getTodayData();
    final week = _getWeekData();
    final month = _getMonthData();
    final allTime = _getAllTimeData();

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Text(
          'See Your Activity!',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue[800],
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Track your learning progress',
          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
        ),
        SizedBox(height: 24),

        // Simple stats display
        _buildSimpleStats(today, week, month, allTime),
      ],
    );
  }

  Widget _buildSimpleStats(
    Map<String, dynamic> today,
    Map<String, dynamic> week,
    Map<String, dynamic> month,
    Map<String, dynamic> allTime,
  ) {
    final int todayTime = _safeGetInt(today, 'totalStudyTime');
    final int todaySessions = _safeGetInt(today, 'sessionsCompleted');
    final int weekTime = _safeGetInt(week, 'totalStudyTime');
    final int monthTime = _safeGetInt(month, 'totalStudyTime');
    final int allTimeTime = _safeGetInt(allTime, 'totalStudyTime');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStatCard(
          'Today',
          '${todayTime}min',
          '$todaySessions sessions',
          const Color.fromARGB(255, 3, 35, 61),
        ),
        SizedBox(height: 12),
        _buildStatCard(
          'This Week',
          '${weekTime}min',
          'Study time',
          const Color.fromARGB(255, 2, 52, 3),
        ),
        SizedBox(height: 12),
        _buildStatCard(
          'This Month',
          '${monthTime}min',
          'Study time',
          const Color.fromARGB(255, 100, 61, 3),
        ),
        SizedBox(height: 12),
        _buildStatCard(
          'All Time',
          '${allTimeTime}min',
          'Total study time',
          const Color.fromARGB(255, 58, 5, 67),
        ),
      ],
    );
  }

  int _safeGetInt(Map<String, dynamic> map, String key) {
    try {
      final dynamic value = map[key];
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      if (value is double) return value.round();
      return 0;
    } catch (e) {
      return 0;
    }
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    Color color,
  ) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedMedal01,
                color: Colors.yellowAccent,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    value,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading your study activity...'),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HugeIcon(
            icon: HugeIcons.strokeRoundedRssError,
            size: 64,
            color: Colors.grey,
          ),
          SizedBox(height: 16),
          Text('Failed to load data'),
          SizedBox(height: 8),
          Text(_errorMessage, textAlign: TextAlign.center),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: _loadActivityData,
            child: Text('Try Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Study Activity'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedRefresh,
              color: Colors.white,
            ),
            onPressed: _loadActivityData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadActivityData,
        child: _isLoading
            ? _buildLoadingState()
            : _errorMessage.isNotEmpty
            ? _buildErrorState()
            : _buildActivityContent(),
      ),
    );
  }
}
