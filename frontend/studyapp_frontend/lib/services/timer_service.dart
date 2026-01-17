import 'package:flutter/material.dart';

class TimerService extends ChangeNotifier {
  final int _workDuration = 20; // 20 minutes work
  final int _breakDuration = 5; // 5 minutes break
  final int _longBreakDuration = 15; // 15 minutes long break
  int _currentSeconds = 20 * 60; // Start with 20 minutes
  bool _isRunning = false;
  bool _isBreakTime = false;
  int _completedSessions = 0;

  int get currentMinutes => _currentSeconds ~/ 60;
  int get currentSeconds => _currentSeconds % 60;
  bool get isRunning => _isRunning;
  bool get isBreakTime => _isBreakTime;
  int get completedSessions => _completedSessions;
  double get totalProgress {
    double progress = (_completedSessions * _workDuration).toDouble();
    if (!_isBreakTime) {
      progress += (_workDuration - currentMinutes);
    }
    return progress;
  }

  TimerService() {
    _resetToWork();
  }

  void startTimer() {
    _isRunning = true;
    _startTimerLoop();
    notifyListeners();
  }

  void pauseTimer() {
    _isRunning = false;
    notifyListeners();
  }

  void resetTimer() {
    _isRunning = false;
    if (_isBreakTime) {
      _resetToBreak();
    } else {
      _resetToWork();
    }
    notifyListeners();
  }

  void _resetToWork() {
    _currentSeconds = _workDuration * 60;
    _isBreakTime = false;
  }

  void _resetToBreak() {
    _currentSeconds =
        (_completedSessions >= 4 ? _longBreakDuration : _breakDuration) * 60;
    _isBreakTime = true;
  }

  void _startTimerLoop() {
    Future.delayed(Duration(seconds: 1), () {
      if (_isRunning) {
        _currentSeconds--;

        if (_currentSeconds <= 0) {
          _handleTimerCompletion();
        } else {
          _startTimerLoop();
        }

        notifyListeners();
      }
    });
  }

  void _handleTimerCompletion() {
    _isRunning = false;

    if (_isBreakTime) {
      // Break completed - start work session
      _isBreakTime = false;
      _resetToWork();
      _showCompletionMessage("Break over! Time to focus! 💪");
    } else {
      // Work session completed
      _completedSessions++;
      _isBreakTime = true;
      _resetToBreak();

      if (_completedSessions >= 4) {
        _showCompletionMessage(
          "🎉 Amazing! You've completed 1 hour! Enjoy your 15-minute break!",
        );
        _completedSessions = 0; // Reset for next cycle
      } else {
        _showCompletionMessage(
          "Great work! Take a $_breakDuration-minute break 🌟",
        );
      }
    }

    notifyListeners();
  }

  void _showCompletionMessage(String message) {
    // This will be handled in the UI
    print("Timer Message: $message");
  }
}
