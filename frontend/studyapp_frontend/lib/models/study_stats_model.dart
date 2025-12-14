class StudyStats {
  final int totalStudyTime;
  final int sessionsCompleted;
  final int? totalStudyDays;

  StudyStats({
    required this.totalStudyTime,
    required this.sessionsCompleted,
    this.totalStudyDays,
  });

  factory StudyStats.fromMap(Map<String, dynamic> map) {
    return StudyStats(
      totalStudyTime: map['totalStudyTime'] ?? 0,
      sessionsCompleted: map['sessionsCompleted'] ?? 0,
      totalStudyDays: map['totalStudyDays'],
    );
  }
}

class StudyOverview {
  final StudyStats today;
  final StudyStats week;
  final StudyStats month;
  final StudyStats allTime;

  StudyOverview({
    required this.today,
    required this.week,
    required this.month,
    required this.allTime,
  });

  factory StudyOverview.fromMap(Map<String, dynamic> map) {
    return StudyOverview(
      today: StudyStats.fromMap(map['today'] ?? {}),
      week: StudyStats.fromMap(map['week'] ?? {}),
      month: StudyStats.fromMap(map['month'] ?? {}),
      allTime: StudyStats.fromMap(map['allTime'] ?? {}),
    );
  }
}
