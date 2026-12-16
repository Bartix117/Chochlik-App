import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/task.dart';
import '../models/study_session.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // Zwraca otwartą bazę danych lub otwiera ją przy pierwszym użyciu
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tasks.db');
    return _database!;
  }

  // Ustala ścieżkę pliku bazy danych w pamięci urządzenia i otwiera bazę SQLite
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // Tworzy tabelę 'tasks' podczas pierwszego uruchomienia aplikacji
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        startTime TEXT,
        endTime TEXT,
        isDone INTEGER NOT NULL
      )
    ''');
    await _createStudySessionsTable(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createStudySessionsTable(db);
    }
  }

  Future<void> _createStudySessionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE study_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        durationMinutes INTEGER NOT NULL,
        taskTitle TEXT,
        completedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE tasks ADD COLUMN startTime TEXT');
      await db.execute('ALTER TABLE tasks ADD COLUMN endTime TEXT');
    }
  }

  Future<List<Task>> getAllTasks() async {
    final db = await database;
    final maps = await db.query('tasks', orderBy: 'id DESC');
    return maps.map((map) => Task.fromMap(map)).toList();
  }

  Future<List<Task>> getTasksByDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'tasks',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
    return maps.map((map) => Task.fromMap(map)).toList();
  }

  // Dodaje nowe zadanie do tabeli 'tasks'
  Future<void> insertTask(Task task) async {
    final db = await database;
    await db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Aktualizuje status ukończenia (isDone) dla zadania o podanym id
  Future<void> updateTaskStatus(String id, bool isDone) async {
    final db = await database;
    await db.update(
      'tasks',
      {'isDone': isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateTask(Task task) async {
    final db = await database;
    await db.update(
      'tasks',
      task.toMap(),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  // Usuwa zadanie o podanym id z bazy danych
  Future<void> deleteTask(String id) async {
    final db = await database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> insertStudySession(StudySession session) async {
    final db = await database;
    await db.insert('study_sessions', session.toMap());
  }

  Future<List<StudySession>> getStudySessionsByDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'study_sessions',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'completedAt DESC',
    );
    return maps.map((map) => StudySession.fromMap(map)).toList();
  }
}
