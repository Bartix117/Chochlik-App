import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../models/task.dart';
import '../widgets/daily_schedule_view.dart';

class HomeScreen extends StatefulWidget {
  final bool isActive;
  final VoidCallback onOpenStudy;

  const HomeScreen({
    super.key,
    this.isActive = true,
    required this.onOpenStudy,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  // null oznacza widok "Wszystkie" (czyli Ważne + Hobby razem)
  TaskCategory? _selectedCategory;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  double _sheetExtent = 0.08;

  List<Task> _tasks = [];

  // Sterowanie rozwinięciem menu ustawień oraz stanem wyciszenia dźwięków
  bool _isSettingsOpen = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _loadSettings();

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _now = DateTime.now();
      });
    });

    _sheetController.addListener(() {
      if (_sheetController.isAttached) {
        setState(() {
          _sheetExtent = _sheetController.size;
          // Zamyka rozwinięte menu ustawień podczas wysuwania dolnej szuflady
          if (_sheetExtent > 0.15 && _isSettingsOpen) {
            _isSettingsOpen = false;
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Odświeżenie listy zadań po powrocie gestem swipe z ekranu kalendarza
    if (!oldWidget.isActive && widget.isActive) {
      _loadTasks();
    }
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _sheetController.dispose();
    super.dispose();
  }

  // Pobiera zadania z bazy danych SQLite wyłącznie dla dzisiejszej daty
  Future<void> _loadTasks() async {
    final String today = Task.formatDate(DateTime.now());
    final tasksFromDb = await DatabaseHelper.instance.getTasksByDate(today);
    if (!mounted) return;
    setState(() {
      _tasks = tasksFromDb;
    });
  }

  // Usuwa zadanie z bazy SQLite i odświeża listę zadań na ekranie
  Future<void> _deleteTask(String id) async {
    await DatabaseHelper.instance.deleteTask(id);
    await _loadTasks();
  }


  Future<void> _toggleTaskDone(Task task) async {
    final bool newStatus = !task.isDone;
    setState(() {
      task.isDone = newStatus;
    });
    await DatabaseHelper.instance.updateTaskStatus(task.id, newStatus);
  }
  
  String get _formattedTime {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  List<Task> get _filteredTasks {
    if (_selectedCategory == null) {
      return _tasks;
    }
    return _tasks.where((t) => t.category == _selectedCategory).toList();
  }

  // Otwiera ekran dodawania nowego zadania i odświeża listę po zapisaniu
  Future<void> _openAddTaskScreen() async {
    // Otwiera pełny ekran i czeka (await), aż użytkownik wróci po dodaniu zadania
    final bool? added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => const AddTaskScreen(),
      ),
    );

    // Jeśli użytkownik zapisał zadanie (a nie zamknął ekranu krzyżykiem X)
    if (added == true) {
      await _loadTasks();
    }
  }
   
  Future<void> _openEditTask(Task task) async {
    final bool? updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => AddTaskScreen(taskToEdit: task),
      ),
    );

    if (updated == true) {
      await _loadTasks();
    }
  }

  // Wczytuje zapisany stan wyciszenia dźwięków z SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMute = prefs.getBool('is_muted') ?? false;
    if (!mounted) return;
    setState(() {
      _isMuted = savedMute;
    });
  }

  // Przełącza wyciszenie dźwięków i zapisuje zmianę w SharedPreferences
  Future<void> _toggleMute() async {
    final bool newValue = !_isMuted;
    setState(() {
      _isMuted = newValue;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_muted', newValue);
  }

  @override
  Widget build(BuildContext context) {
    final double halfProgress =
        ((_sheetExtent - 0.08) / (0.50 - 0.08)).clamp(0.0, 1.0);
    final double fullProgress =
        ((_sheetExtent - 0.50) / (0.88 - 0.50)).clamp(0.0, 1.0);

    final double settingsOpacity = (1.0 - (halfProgress * 1.5)).clamp(0.0, 1.0);
    final double creatureScale = 1.0 - (fullProgress * 0.6);
    final double creatureOpacity = (1.0 - (fullProgress * 1.1)).clamp(0.0, 1.0);
    final double verticalAlignment =
        0.15 - (halfProgress * 0.55) - (fullProgress * 0.30);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              // TYMCZASOWY KWADRAT
              child: Container(
                color: const Color(0xFFF5F3FF),
                child: const Center(
                  child: Text(
                    'TŁO (1080×2400 px)',
                    style: TextStyle(color: Colors.black26, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              // DOCELOWA GRAFIKA
              // child: Image.asset('assets/images/tlo.png', fit: BoxFit.cover),
            ),
            // 1. GÓRA: Wyśrodkowana godzina
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Center(
                child: Text(
                  _formattedTime,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
              ),
            ),

            // 2. ŚRODEK: Chochlik zmniejszajacy sie przy scrollowaniu
            Positioned.fill(
              top: 60,
              bottom: 60,
              child: Align(
                alignment: Alignment(0.0, verticalAlignment),
                child: Opacity(
                  opacity: creatureOpacity,
                  child: Transform.scale(
                    scale: creatureScale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // TYMCZASOWY KWADRAT
                        Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade200,
                            border: Border.all(color: Colors.deepPurple, width: 2),
                          ),
                          child: const Center(
                            child: Text(
                              'CHOCHLIK\n200×200\n(600×600 px)',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        // DOCELOWA GRAFIKA
                        // Image.asset('assets/images/stworek.png', width: 200, height: 200, fit: BoxFit.contain),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: widget.onOpenStudy,
                          icon: const Icon(Icons.menu_book_rounded),
                          label: const Text('Tryb nauki'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // PRAWY GÓRNY RÓG: Rozwijane pionowo w dół menu ustawień (nad warstwą Chochlika)
            Positioned(
              top: 10,
              right: 16,
              child: IgnorePointer(
                ignoring: settingsOpacity < 0.1,
                child: Opacity(
                  opacity: settingsOpacity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Główny kwadratowy przycisk koła zębatego otwierający/zamykający listę
                      Tooltip(
                        message: 'Ustawienia',
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _isSettingsOpen = !_isSettingsOpen;
                            });
                          },
                          // TYMCZASOWY KWADRAT
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _isSettingsOpen
                                  ? Colors.deepPurple
                                  : Colors.deepPurple.shade100,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.deepPurple,
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              Icons.settings_rounded,
                              size: 22,
                              color: _isSettingsOpen
                                  ? Colors.white
                                  : Colors.deepPurple,
                            ),
                          ),
                          // DOCELOWA GRAFIKA
                          // child: Image.asset('assets/images/ustawienia.png', width: 40, height: 40),
                        ),
                      ),
                      // Pionowa lista przycisków rozwijana bezpośrednio pod kołem zębatym
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        child: _isSettingsOpen
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 8),
                                  // Pierwszy przycisk: Wycisz dźwięki
                                  Tooltip(
                                    message: _isMuted
                                        ? 'Włącz dźwięki'
                                        : 'Wycisz dźwięki',
                                    child: GestureDetector(
                                      onTap: _toggleMute,
                                      // TYMCZASOWY KWADRAT
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: _isMuted
                                              ? Colors.deepPurple
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.deepPurple,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Icon(
                                          _isMuted
                                              ? Icons.volume_off_rounded
                                              : Icons.volume_up_rounded,
                                          size: 22,
                                          color: _isMuted
                                              ? Colors.white
                                              : Colors.deepPurple,
                                        ),
                                      ),
                                      // DOCELOWA GRAFIKA
                                      // child: Image.asset(
                                      //   _isMuted ? 'assets/images/dzwiek_off.png' : 'assets/images/dzwiek_on.png',
                                      //   width: 40,
                                      //   height: 40,
                                      // ),
                                    ),
                                  ),
                                  // MIEJSCE NA KOLEJNE PRZYCISKI (np. losowanie zadania):
                                  // const SizedBox(height: 8),
                                  // Kolejny kwadratowy przycisk 40×40...
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3. DÓŁ: Wysuwany arkusz z listą zadań
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.08,
              minChildSize: 0.08,
              maxChildSize: 0.88,
              snap: true,
              snapSizes: const [0.08, 0.50, 0.88],
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 16,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Zadania na dziś',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _openAddTaskScreen,
                            icon: const Icon(Icons.add_rounded),
                            tooltip: 'Dodaj zadanie',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: const Text('Ważne'),
                              selected: _selectedCategory == TaskCategory.wazne,
                              onSelected: (_) => setState(
                                  () => _selectedCategory = TaskCategory.wazne),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: const Text('Wszystkie'),
                              selected: _selectedCategory == null,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = null),
                            ),
                          ),
                          ChoiceChip(
                            label: const Text('Hobby'),
                            selected: _selectedCategory == TaskCategory.hobby,
                            onSelected: (_) => setState(
                                () => _selectedCategory = TaskCategory.hobby),
                          ),
                        ],
                      ),
                      DailyScheduleView(
                        tasks: _filteredTasks,
                        onToggleDone: _toggleTaskDone,
                        onDelete: _deleteTask,
                        onEdit: _openEditTask,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class AddTaskScreen extends StatefulWidget {
  final String? initialDate;
  final Task? taskToEdit;
  const AddTaskScreen({super.key, this.initialDate, this.taskToEdit});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final TextEditingController _titleController = TextEditingController();
  TaskCategory _selectedCategory = TaskCategory.wazne;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _repeatDays = 0;
  TimeOfDay _parseTimeOfDay(String time) {
    final parts = time.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }
  @override
    void initState() {
    super.initState();
    final task = widget.taskToEdit;
    if (task != null) {
      _titleController.text = task.title;
      _selectedCategory = task.category;
      if (task.startTime != null) {
        _startTime = _parseTimeOfDay(task.startTime!);
      }
      if (task.endTime != null) {
        _endTime = _parseTimeOfDay(task.endTime!);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TimeOfDay _addOneHour(TimeOfDay time)
  {
    if(time.hour >= 23)
    {
      return const TimeOfDay(hour: 23, minute: 59);
    }
    return TimeOfDay(hour: time.hour + 1, minute: time.minute);
  }

  Future<void> _pickStartTime() async 
  {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );

    if(picked != null)
    {
      setState(() {
        _startTime = picked;
        final int startMinutes = picked.hour * 60 + picked.minute;
        final int? endMinutes = _endTime == null ? null: _endTime!.hour * 60 + _endTime!.minute;
        if (endMinutes == null || endMinutes <= startMinutes)
        {
          _endTime = _addOneHour(picked);
        }
      });
    }
  }

  Future<void> _pickEndTime() async
  {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? _startTime ?? TimeOfDay.now(),

    );
    if (picked == null)
    {
     return;
    }
    setState((){
      _endTime = picked;
    });
  }

  void _clearTime()
  {
    setState(()
    {
      _startTime= null;
      _endTime=null;
    });
  }

   Future<void> _submit() async {
    final text = _titleController.text.trim();
    if (text.isEmpty) return;

    final editing = widget.taskToEdit;
    final String taskDate =
        editing?.date ?? widget.initialDate ?? Task.formatDate(DateTime.now());
    final String? formattedStart =
        _startTime != null ? _formatTimeOfDay(_startTime!) : null;
    final String? formattedEnd =
        _endTime != null ? _formatTimeOfDay(_endTime!) : null;

    if (editing != null) {
      // Tryb edycji: aktualizujemy tylko to jedno wybrane zadanie
      final updatedTask = Task(
        id: editing.id,
        title: text,
        category: _selectedCategory,
        date: taskDate,
        startTime: formattedStart,
        endTime: formattedEnd,
        isDone: editing.isDone,
      );
      await DatabaseHelper.instance.updateTask(updatedTask);
    } else {
      // Tryb dodawania: pętla zapisuje zadanie (i jego kopie na 30 dni, jeśli wybrano powtarzanie)
      final DateTime baseDate = DateTime.parse(taskDate);
      final int baseId = DateTime.now().millisecondsSinceEpoch;
      final int maxDays = _repeatDays == 0 ? 0 : 30;
      final int step = _repeatDays == 0 ? 1 : _repeatDays;

      for (int dayOffset = 0; dayOffset <= maxDays; dayOffset += step) {
        final DateTime copyDate = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day + dayOffset,
        );
        final newTask = Task(
          id: '${baseId}_$dayOffset',
          title: text,
          category: _selectedCategory,
          date: Task.formatDate(copyDate),
          startTime: formattedStart,
          endTime: formattedEnd,
        );
        await DatabaseHelper.instance.insertTask(newTask);
      }
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }
  @override
  Widget build(BuildContext context) {
     final bool isEditing = widget.taskToEdit != null;
    final String displayedDate = widget.taskToEdit?.date ??
        widget.initialDate ??
        Task.formatDate(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          isEditing ? 'Edytuj zadanie' : 'Nowe zadanie',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Przypisana data: $displayedDate',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.deepPurple,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Treść zadania',
                hintText: 'Co masz do zrobienia?',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Kategoria',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Row(
              children: TaskCategory.values.map((category) {
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(category.label),
                    selected: _selectedCategory == category,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children:[
                Text(
                  'Godzina (opcjonalnie)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  ),
                   if (_startTime != null || _endTime != null)
                  TextButton.icon(
                    onPressed: _clearTime,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Wyczyść'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child:OutlinedButton.icon(
                    onPressed:_pickStartTime,
                    style:OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.deepPurple,
                      side: BorderSide(color: Colors.deepPurple.shade200),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      
                    ),
                    icon: const Icon(Icons.schedule_rounded, size:20),
                    label: Text(_startTime!= null
                                  ?'Od: ${_formatTimeOfDay(_startTime!)}'
                                  :'Od: --:--',
                                  ),
                  ),
                ),
                const SizedBox(width:12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:_startTime == null ? null: _pickEndTime,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.deepPurple,
                      side: BorderSide(color: Colors.deepPurple.shade200),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.watch_later_rounded, size: 20),
                    label: Text(
                      _endTime != null
                        ? 'Do: ${_formatTimeOfDay(_endTime!)}'
                        : 'Do: --:--',
                    ),
                  ),
                ),
              ],
            ),
                        if (!isEditing) ...[
              const SizedBox(height: 24),
              Text(
                'Powtarzanie (przez 30 dni)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: {
                  0: 'Brak',
                  1: 'Codziennie',
                  2: 'Co 2 dni',
                  7: 'Co tydzień',
                }.entries.map((entry) {
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: _repeatDays == entry.key,
                    onSelected: (_) {
                      setState(() {
                        _repeatDays = entry.key;
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const Spacer(),

            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                isEditing ? 'Zapisz zmiany' : 'Dodaj zadanie',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
