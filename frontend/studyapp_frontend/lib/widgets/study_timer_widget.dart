import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart' show ChangeNotifierProvider, Consumer;
import 'package:studyapp_frontend/services/timer_service.dart';

class StudyTimerWidget extends StatefulWidget {
  const StudyTimerWidget({super.key});

  @override
  _StudyTimerWidgetState createState() => _StudyTimerWidgetState();
}

class _StudyTimerWidgetState extends State<StudyTimerWidget> {
  int _seconds = 20 * 60; // Start with 20 minutes
  bool _isRunning = false;
  bool _isBreakTime = false;
  int _completedSessions = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    print("✅ SimpleStudyTimer initialized");
    _resetTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
    print("❌ SimpleStudyTimer disposed");
  }

  void _startTimer() {
    print("▶️ Starting timer");
    setState(() {
      _isRunning = true;
    });

    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_seconds > 0) {
          _seconds--;
          print("⏰ Time left: $_seconds seconds");
        } else {
          _handleTimerCompletion();
        }
      });
    });
  }

  void _pauseTimer() {
    print("⏸️ Pausing timer");
    setState(() {
      _isRunning = false;
    });
    _timer?.cancel();
  }

  void _resetTimer() {
    print("🔄 Resetting timer");
    setState(() {
      _isRunning = false;
      _seconds = _isBreakTime
          ? (_completedSessions >= 4 ? 15 * 60 : 5 * 60)
          : 20 * 60;
    });
    _timer?.cancel();
  }

  void _handleTimerCompletion() {
    print("🎯 Timer completed");
    _timer?.cancel();

    setState(() {
      _isRunning = false;

      if (_isBreakTime) {
        // Break completed, start work session
        _isBreakTime = false;
        _seconds = 20 * 60;
        print("💪 Starting work session");
      } else {
        // Work session completed
        _completedSessions++;
        _isBreakTime = true;
        _seconds = (_completedSessions >= 4) ? 15 * 60 : 5 * 60;
        print("✅ Work session $_completedSessions completed");

        if (_completedSessions >= 4) {
          print("🎉 1 hour completed! Long break time");
          _completedSessions = 0; // Reset for next cycle
        }
      }
    });
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  double get _progress {
    int totalSeconds = _isBreakTime
        ? ((_completedSessions >= 4) ? 15 * 60 : 5 * 60)
        : 20 * 60;
    return 1 - (_seconds / totalSeconds);
  }

  @override
  Widget build(BuildContext context) {
    print("🏗️ Building SimpleStudyTimer UI");

    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Progress bar
          Container(
            width: double.infinity,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: Duration(milliseconds: 300),
                  width: MediaQuery.of(context).size.width * _progress,
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isBreakTime
                          ? [Colors.green, Colors.lightGreen]
                          : [Colors.blue, Colors.lightBlue],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 20),

          // Session progress indicators
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(4, (index) {
              bool isCompleted = _completedSessions > index;
              return Column(
                children: [
                  Icon(
                    Icons.eco,
                    color: isCompleted ? Colors.green : Colors.grey[400],
                    size: 30,
                  ),
                  SizedBox(height: 4),
                  Text(
                    '${(index + 1) * 20}min',
                    style: TextStyle(
                      fontSize: 12,
                      color: isCompleted ? Colors.green : Colors.grey[600],
                    ),
                  ),
                ],
              );
            }),
          ),

          SizedBox(height: 30),

          // Timer display
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _isBreakTime ? Colors.green[50] : Colors.blue[50],
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: _isBreakTime ? Colors.green : Colors.blue,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Text(
                  _isBreakTime ? 'BREAK TIME' : 'STUDY TIME',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _isBreakTime ? Colors.green : Colors.blue,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  _formatTime(_seconds),
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: _isBreakTime ? Colors.green : Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 30),

          // Session info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildInfoItem('Sessions', '$_completedSessions/4'),
              _buildInfoItem('Next', _isBreakTime ? 'Break' : 'Study'),
              _buildInfoItem('Progress', '${(_progress * 100).round()}%'),
            ],
          ),

          SizedBox(height: 20),

          // Control buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!_isRunning)
                ElevatedButton.icon(
                  onPressed: _startTimer,
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedPlay,
                    size: 20,
                    color: Colors.white,
                  ),
                  label: Text('Start'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              if (_isRunning)
                ElevatedButton.icon(
                  onPressed: _pauseTimer,
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedPause,
                    size: 20,
                    color: Colors.white,
                  ),
                  label: Text('Pause'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _resetTimer,
                icon: Icon(Icons.refresh),
                label: Text('Reset'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),

          // Motivational message
          if (_completedSessions >= 4)
            Padding(
              padding: EdgeInsets.only(top: 20),
              child: Text(
                "🎉 Amazing! You've completed 1 hour! Enjoy your 15-minute break!",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String value) {
    return Column(
      children: [
        Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
