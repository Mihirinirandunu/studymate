import 'package:flutter/material.dart';
import 'dart:async';
import 'package:hugeicons/hugeicons.dart';
import 'package:confetti/confetti.dart';
import 'package:studyapp_frontend/services/study_service.dart';

class WorkingTimerV3 extends StatefulWidget {
  const WorkingTimerV3({super.key});

  @override
  _WorkingTimerV3State createState() => _WorkingTimerV3State();
}

class _WorkingTimerV3State extends State<WorkingTimerV3> {
  void _saveStudySessionToBackend(int sessionDuration) async {
    print('💽 === SAVE SESSION METHOD CALLED ===');
    print('⏱️ Session duration: $sessionDuration minutes');
    print('👤 Current completed sessions: $_completedSessions');

    try {
      print('🕐 Calculating time range...');
      final startTime = DateTime.now().subtract(
        Duration(minutes: sessionDuration),
      );
      final endTime = DateTime.now();
      print('📅 Start: $startTime, End: $endTime');

      // Use a simple test user ID
      final testUserId = 'test-user-flutter';
      print('🔑 Using test user ID: $testUserId');

      print('📤 Calling StudyService.saveStudySession...');

      final success = await StudyService.saveStudySession(
        userId: testUserId,
        startTime: startTime,
        endTime: endTime,
        duration: sessionDuration,
        sessionType: 'work',
        completedSessions: _completedSessions,
        totalStudyTime: _completedSessions * 20,
      );

      print('📨 StudyService returned: $success');

      if (success) {
        print('🎉 ✅ SUCCESS: Session saved to database!');
      } else {
        print('❌ FAILED: StudyService returned false');
      }
    } catch (e, stackTrace) {
      print('💀 EXCEPTION in _saveStudySessionToBackend:');
      print('❌ Error: $e');
      print('📋 Stack trace: $stackTrace');
    }

    print('💾 === SAVE SESSION METHOD COMPLETED ===');
  }

  int _seconds = 20 * 60; // 20 minutes study
  bool _isRunning = false;
  bool _isBreakTime = false;
  int _completedSessions = 0;
  Timer? _timer;
  late ConfettiController _confettiController;
  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: Duration(seconds: 5));
    print("✅ WorkingTimerV3 initialized");
  }

  @override
  void dispose() {
    print("❌ WorkingTimerV3 disposed");
    _timer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  void _startTimer() {
    print('▶️ START TIMER called');
    setState(() {
      _isRunning = true;
    });

    print('⏰ Timer periodic started (1-second intervals)');
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_seconds > 0) {
          _seconds--;
          // Print every 30 seconds to see it's working
          if (_seconds % 30 == 0) {
            print('⏱️ Time remaining: ${_seconds ~/ 60}:${_seconds % 60}');
          }
        } else {
          print('🛎️ TIMER REACHED ZERO - Calling _handleTimerCompletion');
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
          ? (_completedSessions >= 3 ? 15 * 60 : 5 * 60)
          : 20 * 60;
      _showConfetti = false;
      _confettiController.stop();
    });
    _timer?.cancel();
  }

  void _handleTimerCompletion() {
    print('🕒 === TIMER COMPLETION STARTED ===');
    print('⏰ Current time: ${DateTime.now()}');
    print(
      '📊 Pre-state - isBreakTime: $_isBreakTime, completedSessions: $_completedSessions, isRunning: $_isRunning',
    );

    // Cancel the timer first
    _timer?.cancel();
    print('✅ Timer cancelled');

    setState(() {
      print('🔄 setState called');
      _isRunning = false;
      print('⏸️ Timer stopped (_isRunning set to false)');

      if (_isBreakTime) {
        print('💤 BREAK COMPLETED - Starting study session');
        _isBreakTime = false;
        _seconds = 20 * 60;
        print('📚 Study session started (20 minutes)');
      } else {
        print('🎯 STUDY SESSION COMPLETED - Processing...');

        // Increment session counter
        int oldSessions = _completedSessions;
        _completedSessions++;
        print('📈 Sessions incremented: $oldSessions → $_completedSessions');

        _isBreakTime = true;
        _seconds = 5 * 60;
        print('☕ Break started (5 minutes)');

        // Save the completed study session
        print('💾 CALLING _saveStudySessionToBackend...');
        _saveStudySessionToBackend(20);

        // Check if we completed 3 sessions
        if (_completedSessions >= 3) {
          print('🏆 3 SESSIONS COMPLETED! Resetting counter to 0');
          _completedSessions = 0;
        }
      }

      print(
        '📊 Post-state - isBreakTime: $_isBreakTime, completedSessions: $_completedSessions',
      );
    });

    print('🏁 === TIMER COMPLETION FINISHED ===');
  }

  /* void _saveStudySessionToBackend({
    required DateTime startTime,
    required DateTime endTime,
    required int duration,
    required int completedSessions,
    required int totalStudyTime,
  }) async {
    try {
      final success = await StudyService.saveStudySession(
        userId: 'current_user_id', // Get from your auth system
        startTime: startTime,
        endTime: endTime,
        duration: duration,
        sessionType: 'work',
        completedSessions: completedSessions,
        totalStudyTime: totalStudyTime,
      );

      if (success) {
        print('✅ Study session saved to database');
      } else {
        print('❌ Failed to save study session');
      }
    } catch (e) {
      print('❌ Error saving study session: $e');
    }
  }*/

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  double get _progress {
    int totalSeconds = _isBreakTime
        ? ((_completedSessions >= 3) ? 15 * 60 : 5 * 60)
        : 20 * 60;
    double progress = 1 - (_seconds / totalSeconds);
    return progress.clamp(0.0, 1.0);
  }

  double get _totalProgress {
    double totalStudyTime =
        (_completedSessions * 20) + (_isBreakTime ? 0 : (20 - (_seconds / 60)));
    return (totalStudyTime / 60).clamp(0.0, 1.0);
  }

  String get _plantStage {
    if (_completedSessions >= 3) return '🌳';
    if (_completedSessions >= 2) return '🌿';
    if (_completedSessions >= 1) return '🌱';
    return '🪴';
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

    return Stack(
      children: [
        Container(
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
                    'Session Progress (${_isBreakTime ? (_completedSessions >= 3 ? '15 min break' : '5 min break') : '20 min study'})',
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            double progressWidth =
                                constraints.maxWidth * _progress;
                            progressWidth = progressWidth.clamp(
                              0.0,
                              constraints.maxWidth,
                            );

                            return AnimatedContainer(
                              duration: Duration(milliseconds: 300),
                              width: progressWidth,
                              height: 20,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: _isBreakTime
                                      ? [Colors.green, Colors.lightGreen]
                                      : [Colors.blue, Colors.lightBlue],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Gamification: Growing Plants
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(3, (index) {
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

              // Timer Display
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

              // Stats Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('Sessions', style: TextStyle(fontSize: 12)),
                      Text(
                        '$_completedSessions/3',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text('Next', style: TextStyle(fontSize: 12)),
                      Text(
                        _isBreakTime ? 'Study' : 'Break',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text('Progress', style: TextStyle(fontSize: 12)),
                      Text(
                        '${(_progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              SizedBox(height: 20),

              // Control Buttons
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
              SizedBox(height: 10),
              // Overall Progress - 3 sessions of 20 minutes = 1 hour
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            double progressWidth =
                                constraints.maxWidth * (_completedSessions / 3);
                            progressWidth = progressWidth.clamp(
                              0.0,
                              constraints.maxWidth,
                            );

                            return AnimatedContainer(
                              duration: Duration(milliseconds: 500),
                              width: progressWidth,
                              height: 15,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.purple, Colors.deepPurple],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    '$_completedSessions/3 sessions completed',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),

              SizedBox(height: 20),

              // Congratulations Message with Confetti
              if (_showConfetti)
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
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.purple[700],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 8),
                        Text(
                          "Take a well-deserved 15-minute break!",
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
        ),

        // Confetti Animation
        if (_showConfetti)
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: -1.0, // pi value - straight up
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
              ],
            ),
          ),

        // Additional confetti from sides
        if (_showConfetti)
          Align(
            alignment: Alignment.centerLeft,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: 0, // right
              emissionFrequency: 0.05,
              numberOfParticles: 10,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.yellow,
                Colors.red,
              ],
            ),
          ),

        if (_showConfetti)
          Align(
            alignment: Alignment.centerRight,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: 3.14, 
              emissionFrequency: 0.05,
              numberOfParticles: 10,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.teal,
              ],
            ),
          ),
      ],
    );
  }
}
