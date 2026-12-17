
import 'dart:convert';
enum TaskCategory {
  wazne('Ważne'),
  hobby('Hobby');

  final String label;
  const TaskCategory(this.label);
}
class Subtask {
  final String title;
  bool isDone;

  Subtask({
    required this.title,
    this.isDone = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'isDone': isDone,
    };
  }

  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      title: map['title'] as String,
      isDone: (map['isDone'] as bool?) ?? false,
    );
  }
}

class Task {
  final String id;
  final String title;
  final TaskCategory category;
  final String date; // Data zadania w formacie 'YYYY-MM-DD'
  final String? startTime; // HH:MM
  final String? endTime;// HH:MM
  final String? description;
  final List<Subtask> subtasks;
  bool isDone;

  Task({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    this.startTime,
    this.endTime,
    this.description,
    this.subtasks = const [],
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
      'description': description,
      'subtasks': jsonEncode(subtasks.map((s) => s.toMap()).toList()),
      'isDone': isDone ? 1 : 0,
    };
  }

  // Odtwarza obiekt Task z wiersza pobranego z bazy SQLite
  factory Task.fromMap(Map<String, dynamic> map) {
    final String? rawSubtasks = map['subtasks'] as String?;
    final List<Subtask> parsedSubtasks =
        (rawSubtasks != null && rawSubtasks.isNotEmpty)
            ? (jsonDecode(rawSubtasks) as List<dynamic>)
                .map((item) => Subtask.fromMap(item as Map<String, dynamic>))
                .toList()
            : [];
    return Task(
      id: map['id'] as String,
      title: map['title'] as String,
      category: TaskCategory.values.byName(map['category'] as String),
      date: map['date'] as String,
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      description: map['description'] as String?,
      subtasks: parsedSubtasks,
      isDone: (map['isDone'] as int) == 1,
    );
  }
}
