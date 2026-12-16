class StudySession {
  final String date;
  final int durationMinutes;
  final String? taskTitle;
  final String completedAt;

  const StudySession({
    required this.date,
    required this.durationMinutes,
    required this.completedAt,
    this.taskTitle,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'durationMinutes': durationMinutes,
      'taskTitle': taskTitle,
      'completedAt': completedAt,
    };
  }

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      date: map['date'] as String,
      durationMinutes: map['durationMinutes'] as int,
      taskTitle: map['taskTitle'] as String?,
      completedAt: map['completedAt'] as String,
    );
  }
}
