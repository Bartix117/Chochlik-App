enum TaskCategory {
  wazne('Ważne'),
  hobby('Hobby');

  final String label;
  const TaskCategory(this.label);
}

class Task {
  final String id;
  final String title;
  final TaskCategory category;
  final String date; // Data zadania w formacie 'YYYY-MM-DD'
  final String? startTime; // HH:MM
  final String? endTime;// HH:MM
  bool isDone;

  Task({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    this.startTime,
    this.endTime,
    this.isDone = false,
  });

  // Pomocnicza metoda zamieniająca DateTime na tekst 'YYYY-MM-DD'
  static String formatDate(DateTime dt) {
    final year = dt.year.toString();
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  // Zamienia obiekt Task na mapę zgodną z kolumnami tabeli SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'isDone': isDone ? 1 : 0,
    };
  }

  // Odtwarza obiekt Task z wiersza pobranego z bazy SQLite
  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      category: TaskCategory.values.byName(map['category'] as String),
      date: map['date'] as String,
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isDone: (map['isDone'] as int) == 1,
    );
  }
}
