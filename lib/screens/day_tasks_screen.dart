import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/task.dart';
import 'home_screen.dart';

class DayTasksScreen extends StatefulWidget {
  final DateTime selectedDate;

  const DayTasksScreen({super.key, required this.selectedDate});

  @override
  State<DayTasksScreen> createState() => _DayTasksScreenState();
}

class _DayTasksScreenState extends State<DayTasksScreen> {
  // Lista zadań z bazy SQLite dla wybranego dnia
  List<Task> _dayTasks = [];

  static const List<String> _fullWeekDays = [
    'PONIEDZIAŁEK',
    'WTOREK',
    'ŚRODA',
    'CZWARTEK',
    'PIĄTEK',
    'SOBOTA',
    'NIEDZIELA',
  ];

  static const List<String> _fullMonths = [
    'STYCZEŃ',
    'LUTY',
    'MARZEC',
    'KWIECIEŃ',
    'MAJ',
    'CZERWIEC',
    'LIPIEC',
    'SIERPIEŃ',
    'WRZESIEŃ',
    'PAŹDZIERNIK',
    'LISTOPAD',
    'GRUDZIEŃ',
  ];

  String get _dateString => Task.formatDate(widget.selectedDate);

  @override
  void initState() {
    super.initState();
    _loadDayTasks();
  }

  // Pobiera z bazy SQLite zadania przypisane do wybranego dnia
  Future<void> _loadDayTasks() async {
    final tasks = await DatabaseHelper.instance.getTasksByDate(_dateString);
    if (!mounted) return;
    setState(() {
      _dayTasks = tasks;
    });
  }

  // Otwiera ekran dodawania nowego zadania z ustawioną datą tego dnia
  Future<void> _openAddNewTask() async {
    final bool? added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => AddTaskScreen(initialDate: _dateString),
      ),
    );

    if (added == true) {
      await _loadDayTasks();
    }
  }

  // Otwiera okno z listą istniejących zadań i kopiuje wybrane zadanie na ten dzień
  Future<void> _openAddExistingTaskDialog() async {
    final allTasks = await DatabaseHelper.instance.getAllTasks();

    // Zbieramy unikalne zadania po tytule, żeby nie powtarzały się wielokrotnie
    final List<Task> uniqueTasks = [];
    final Set<String> seenTitles = {};
    for (final task in allTasks) {
      if (seenTitles.add(task.title)) {
        uniqueTasks.add(task);
      }
    }

    if (!mounted) return;

    final Task? selectedTask = await showDialog<Task>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Wybierz istniejące zadanie'),
          content: uniqueTasks.isEmpty
              ? const Text('Brak zapisanych zadań w bazie danych.')
              : SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: uniqueTasks.map((task) {
                        return ListTile(
                          title: Text(task.title),
                          subtitle: Text(task.category.label),
                          onTap: () => Navigator.pop(dialogContext, task),
                        );
                      }).toList(),
                    ),
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Anuluj'),
            ),
          ],
        );
      },
    );

    if (selectedTask == null) return;

    // Tworzymy kopię wybranego zadania z nowym id i datą bieżącego ekranu
    final copiedTask = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: selectedTask.title,
      category: selectedTask.category,
      date: _dateString,
      isDone: false,
    );

    await DatabaseHelper.instance.insertTask(copiedTask);
    await _loadDayTasks();
  }

  // Usuwa zadanie z bazy SQLite i odświeża listę
  Future<void> _deleteTask(String id) async {
    await DatabaseHelper.instance.deleteTask(id);
    await _loadDayTasks();
  }

  @override
  Widget build(BuildContext context) {
    final String weekDayName = _fullWeekDays[widget.selectedDate.weekday - 1];
    final String monthName = _fullMonths[widget.selectedDate.month - 1];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Plan dnia',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            // TYMCZASOWY KWADRAT
            child: Container(
              color: const Color(0xFFF5F3FF),
              child: const Center(
                child: Text(
                  'TŁO DNIA (1080×2400 px)',
                  style: TextStyle(
                    color: Colors.black26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // DOCELOWA GRAFIKA
            // child: Image.asset('assets/images/tlo_dzien.png', fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // a) Nagłówek dnia: dzień tygodnia po lewej, koło z numerem na środku, miesiąc po prawej
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          weekDayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(
                        color: Colors.deepPurple,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${widget.selectedDate.day}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          monthName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // b) Pozioma linia oddzielająca nagłówek od przycisków
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(
                    height: 1,
                    thickness: 1.5,
                    color: Colors.deepPurple.shade100,
                  ),
                ),

                // c) Przycisk 1: Dodaj nowe zadanie (większy)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _openAddNewTask,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.deepPurple.shade100,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          // TYMCZASOWY KWADRAT
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.shade50,
                              border: Border.all(
                                color: Colors.deepPurple,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Center(
                              child: Text(
                                '+',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            ),
                          ),
                          // DOCELOWA GRAFIKA
                          // Image.asset('assets/images/dodaj_nowe.png', width: 38, height: 38),
                          const SizedBox(width: 14),
                          const Text(
                            'Dodaj nowe zadanie',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Przycisk 2: Dodaj istniejące zadanie (mniejszy i lekko wcięty)
                Padding(
                  padding: const EdgeInsets.only(left: 28, top: 10),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _openAddExistingTaskDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.deepPurple.shade100,
                          ),
                        ),
                        child: Row(
                          children: [
                            // TYMCZASOWY KWADRAT
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade50,
                                border: Border.all(
                                  color: Colors.deepPurple,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Center(
                                child: Text(
                                  '+',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                              ),
                            ),
                            // DOCELOWA GRAFIKA
                            // Image.asset('assets/images/dodaj_istniejace.png', width: 28, height: 28),
                            const SizedBox(width: 12),
                            const Text(
                              'Dodaj istniejące zadanie',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // d) Lista zadań przypisanych do tego dnia
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: _dayTasks.isEmpty
                        ? const Center(
                            child: Text(
                              'Brak zadań zaplanowanych na ten dzień.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _dayTasks.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final task = _dayTasks[index];
                              return CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: task.isDone,
                                title: Text(
                                  task.title,
                                  style: TextStyle(
                                    decoration: task.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: task.isDone
                                        ? Colors.grey
                                        : Colors.black87,
                                  ),
                                ),
                                subtitle: Text(task.category.label),
                                secondary: IconButton(
                                  tooltip: 'Usuń zadanie',
                                  // TYMCZASOWY KWADRAT
                                  icon: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade100,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'X',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // DOCELOWA GRAFIKA
                                  // icon: Image.asset('assets/images/usun.png', width: 28, height: 28),
                                  onPressed: () => _deleteTask(task.id),
                                ),
                                onChanged: (value) async {
                                  final bool newStatus = value ?? false;
                                  setState(() {
                                    task.isDone = newStatus;
                                  });
                                  // Zapisuje nowy status ukończenia zadania w bazie SQLite
                                  await DatabaseHelper.instance
                                      .updateTaskStatus(task.id, newStatus);
                                },
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
