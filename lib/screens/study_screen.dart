import 'dart:async';

import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/study_session.dart';
import '../models/task.dart';

class StudyScreen extends StatefulWidget {
  final VoidCallback onExit;

  const StudyScreen({super.key, required this.onExit});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  static const List<int> _focusPresets = [15, 25, 45, 60];
  static const int _breakMinutes = 5;

  Timer? _timer;
  DateTime? _deadline;
  int _focusMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _isRunning = false;
  bool _isBreak = false;
  bool _timerCompleted = false;
  String? _selectedTaskId;
  List<Task> _tasks = [];
  List<StudySession> _todaySessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    final date = Task.formatDate(DateTime.now());
    final results = await Future.wait([
      DatabaseHelper.instance.getAllTasks(),
      DatabaseHelper.instance.getStudySessionsByDate(date),
    ]);
    if (!mounted) return;
    setState(() {
      _tasks = results[0] as List<Task>;
      _todaySessions = results[1] as List<StudySession>;
      _isLoading = false;
    });
  }

  void _startTimer() {
    if (_remainingSeconds <= 0) return;
    _deadline = DateTime.now().add(Duration(seconds: _remainingSeconds));
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final remaining = _deadline!
          .difference(DateTime.now())
          .inSeconds
          .clamp(0, 1 << 31)
          .toInt();
      if (remaining == 0) {
        _finishTimer();
      } else if (mounted) {
        setState(() => _remainingSeconds = remaining);
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    _timer = null;
    _remainingSeconds = _deadline!
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 1 << 31)
        .toInt();
    setState(() => _isRunning = false);
  }

  Future<void> _finishTimer() async {
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _remainingSeconds = 0;
      _timerCompleted = true;
    });

    if (!_isBreak) {
      Task? selectedTask;
      for (final task in _tasks) {
        if (task.id == _selectedTaskId) {
          selectedTask = task;
          break;
        }
      }
      await DatabaseHelper.instance.insertStudySession(
        StudySession(
          date: Task.formatDate(DateTime.now()),
          durationMinutes: _focusMinutes,
          taskTitle: selectedTask?.title,
          completedAt: DateTime.now().toIso8601String(),
        ),
      );
      await _loadData();
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _isRunning = false;
      _timerCompleted = false;
      _remainingSeconds =
          (_isBreak ? _breakMinutes : _focusMinutes) *
          Duration.secondsPerMinute;
    });
  }

  void _selectFocusDuration(int minutes) {
    setState(() {
      _focusMinutes = minutes;
      _isBreak = false;
      _timerCompleted = false;
      _remainingSeconds = minutes * Duration.secondsPerMinute;
    });
  }

  void _startBreak() {
    setState(() {
      _isBreak = true;
      _timerCompleted = false;
      _remainingSeconds = _breakMinutes * Duration.secondsPerMinute;
    });
    _startTimer();
  }

  void _returnToFocus() {
    setState(() {
      _isBreak = false;
      _timerCompleted = false;
      _remainingSeconds = _focusMinutes * Duration.secondsPerMinute;
    });
  }

  String get _formattedTime {
    final minutes = (_remainingSeconds ~/ Duration.secondsPerMinute)
        .toString()
        .padLeft(2, '0');
    final seconds = (_remainingSeconds % Duration.secondsPerMinute)
        .toString()
        .padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final totalMinutes = _todaySessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Wróć do ekranu głównego',
          onPressed: widget.onExit,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Tryb nauki',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  _buildTimerCard(),
                  const SizedBox(height: 16),
                  _buildTaskSelector(),
                  const SizedBox(height: 16),
                  _buildTodaySummary(totalMinutes),
                ],
              ),
            ),
    );
  }

  Widget _buildTimerCard() {
    final color = _isBreak ? Colors.teal : Colors.deepPurple;
    final title = _isBreak ? 'Przerwa' : 'Czas na skupienie';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: _timerCompleted
                      ? 0
                      : _remainingSeconds /
                            ((_isBreak ? _breakMinutes : _focusMinutes) *
                                Duration.secondsPerMinute),
                  strokeWidth: 10,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                Center(
                  child: Text(
                    _formattedTime,
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (!_isBreak) ...[
            const Text('Długość sesji'),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: _focusPresets.map((minutes) {
                return ChoiceChip(
                  label: Text('$minutes min'),
                  selected: _focusMinutes == minutes,
                  onSelected: _isRunning
                      ? null
                      : (_) => _selectFocusDuration(minutes),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          if (_timerCompleted)
            FilledButton.icon(
              onPressed: _isBreak ? _returnToFocus : _startBreak,
              icon: Icon(
                _isBreak ? Icons.menu_book_rounded : Icons.coffee_rounded,
              ),
              label: Text(
                _isBreak
                    ? 'Wróć do nauki'
                    : 'Rozpocznij przerwę ($_breakMinutes min)',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: color,
                minimumSize: const Size.fromHeight(48),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isRunning ? _pauseTimer : _startTimer,
                    icon: Icon(
                      _isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _isRunning
                          ? 'Pauza'
                          : _remainingSeconds ==
                                (_isBreak ? _breakMinutes : _focusMinutes) *
                                    Duration.secondsPerMinute
                          ? 'Rozpocznij'
                          : 'Wznów',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  onPressed: _resetTimer,
                  tooltip: 'Zresetuj timer',
                  icon: const Icon(Icons.restart_alt_rounded),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: BorderSide(color: color.withValues(alpha: 0.4)),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          Text(
            _timerCompleted
                ? (_isBreak
                      ? 'Przerwa zakończona. Gotowy na kolejną sesję?'
                      : 'Świetna robota! Sesja została zapisana.')
                : _isBreak
                ? 'Odpocznij przez chwilę, potem wróć do nauki.'
                : 'Skup się na jednym zadaniu. Przerwa czeka po sesji.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Czego się uczysz?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedTaskId ?? '',
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF5F3FF),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Bez przypisanego zadania'),
              ),
              ..._tasks.map(
                (task) => DropdownMenuItem(
                  value: task.id,
                  child: Text(task.title, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: _isRunning
                ? null
                : (value) => setState(
                    () => _selectedTaskId = value == null || value.isEmpty
                        ? null
                        : value,
                  ),
          ),
          if (_tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Możesz rozpocząć sesję bez zadania lub dodać zadanie na ekranie głównym.',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTodaySummary(int totalMinutes) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dzisiaj',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _summaryValue(Icons.timer_outlined, '$totalMinutes min', 'nauki'),
              const SizedBox(width: 24),
              _summaryValue(
                Icons.check_circle_outline_rounded,
                '${_todaySessions.length}',
                'sesje',
              ),
            ],
          ),
          if (_todaySessions.isNotEmpty) ...[
            const Divider(height: 24),
            ..._todaySessions.take(5).map((session) {
              final time = DateTime.tryParse(session.completedAt);
              final timeLabel = time == null
                  ? ''
                  : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(session.taskTitle ?? 'Nauka bez zadania'),
                subtitle: Text('$timeLabel • ${session.durationMinutes} min'),
              );
            }),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Ukończona sesja pojawi się tutaj.',
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryValue(IconData icon, String value, String label) {
    return Row(
      children: [
        Icon(icon, color: Colors.deepPurple),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(label, style: TextStyle(color: Colors.grey.shade700)),
          ],
        ),
      ],
    );
  }
}
