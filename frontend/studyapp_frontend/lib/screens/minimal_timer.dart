// working_timer_v3.dart
import 'package:flutter/material.dart';
import 'dart:async';

import 'package:hugeicons/hugeicons.dart';

class WorkingTimerV3 extends StatefulWidget {
  @override
  _WorkingTimerV3State createState() => _WorkingTimerV3State();
}

class _WorkingTimerV3State extends State<WorkingTimerV3> {
  int _seconds = 20 * 60;
  bool _isRunning = false;
  bool _isBreakTime = false;
  int _completedSessions = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    print("✅ WorkingTimerV3 initialized");
  }

  @override
  void dispose() {
    print("❌ WorkingTimerV3 disposed");
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    setState(() {
      _isRunning = true;
    });

    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_seconds > 0) {
          _seconds--;
        } else {
          _handleTimerCompletion();
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() {
      _isRunning = false;
    });
    _timer?.cancel();
  }

  void _resetTimer() {
    setState(() {
      _isRunning = false;
      _seconds = _isBreakTime
          ? (_completedSessions >= 3
                ? 15 * 60
                : 5 * 60) // Changed to 3 sessions
          : 20 * 60;
    });
    _timer?.cancel();
  }

  void _handleTimerCompletion() {
    _timer?.cancel();

    setState(() {
      _isRunning = false;

      if (_isBreakTime) {
        _isBreakTime = false;
        _seconds = 20 * 60;
      } else {
        _completedSessions++;
        _isBreakTime = true;
        _seconds = (_completedSessions >= 3) ? 15 * 60 : 5 * 60;

        if (_completedSessions >= 3) {
          _completedSessions = 0;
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
        ? ((_completedSessions >= 3) ? 15 * 60 : 5 * 60)
        : 20 * 60;
    return 1 - (_seconds / totalSeconds);
  }

  double get _totalProgress {
    // Overall progress towards 1 hour (60 minutes)
    double totalStudyTime =
        (_completedSessions * 20) + (_isBreakTime ? 0 : (20 - (_seconds / 60)));
    return totalStudyTime / 60; // 60 minutes = 1 hour
  }

  String get _plantStage {
    if (_completedSessions >= 3) return '🌳'; // Fully grown tree
    if (_completedSessions >= 2) return '🌿'; // Medium plant
    if (_completedSessions >= 1) return '🌱'; // Small plant
    return '🪴'; // Seedling
  }

  String get _plantDescription {
    if (_completedSessions >= 3) return 'Fully Grown!';
    if (_completedSessions >= 2) return 'Growing Fast!';
    if (_completedSessions >= 1) return 'Starting to Grow';
    return 'New Seedling';
  }

  @override
  Widget build(BuildContext context) {
    print("🏗️ WorkingTimerV3 building...");

    return Container(
      padding: EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _isBreakTime ? '⏰ BREAK TIME' : '⏰ STUDY TIME',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _isBreakTime ? Colors.green : Colors.blue[700],
            ),
          ),
          SizedBox(height: 20),

          // Progress Bar
          Column(
            children: [
              Text(
                'Session Progress (${_isBreakTime ? '5 min break' : '20 min study'})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 8),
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
            ],
          ),
          SizedBox(height: 20),

          // Gamification: Growing Plants (NEW)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(4, (index) {
              bool isCompleted = _completedSessions > index;
              return Column(
                children: [
                  Icon(
                    HugeIcons.strokeRoundedEcoEnergy,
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

          SizedBox(height: 20),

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
                    color: _isBreakTime ? Colors.green : Colors.blue[700],
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  _formatTime(_seconds),
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: _isBreakTime ? Colors.green : Colors.blue[700],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text('Sessions', style: TextStyle(fontSize: 12)),
                  Text(
                    '$_completedSessions/4',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                children: [
                  Text('Next', style: TextStyle(fontSize: 12)),
                  Text(
                    _isBreakTime ? 'Study' : 'Break',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                children: [
                  Text('Progress', style: TextStyle(fontSize: 12)),
                  Text(
                    '${(_progress * 100).round()}%',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!_isRunning)
                ElevatedButton.icon(
                  onPressed: _startTimer,
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedPlay,
                    color: Colors.white,
                  ),
                  label: Text('Start'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              if (_isRunning)
                ElevatedButton.icon(
                  onPressed: _pauseTimer,
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedPause,
                    color: Colors.white,
                  ),
                  label: Text('Pause'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
              SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _resetTimer,
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedRefresh,
                  color: Colors.white,
                ),
                label: Text('Reset'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),

          SizedBox(height: 20),

          // Overall Progress - 3 sessions of 20 minutes
          Column(
            children: [
              Text(
                'Overall Progress (${_completedSessions * 20}/60 minutes)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                ),
              ),
              SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 15,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: 500),
                      width:
                          MediaQuery.of(context).size.width *
                          (_completedSessions / 3),
                      height: 15,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.purple, Colors.deepPurple],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 5),
              Text(
                '${_completedSessions}/3 sessions completed',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),

          SizedBox(height: 20),
          if (_completedSessions >= 3)
            Padding(
              padding: EdgeInsets.only(top: 20),
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.purple),
                ),
                child: Column(
                  children: [
                    Text(
                      "🎉 CONGRATULATIONS! 🎉",
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.purple[800],
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "You've completed 1 hour of focused study!\nYour plant is fully grown! 🌳",
                      style: TextStyle(fontSize: 14, color: Colors.purple[700]),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Take a well-deserved break!",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.purple[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
