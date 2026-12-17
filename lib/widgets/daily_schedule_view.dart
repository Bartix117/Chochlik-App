import 'package:flutter/material.dart';
import '../models/task.dart';
import 'task_details_sheet.dart';

class DailyScheduleView extends StatefulWidget {
 
  static const int totalHours = 24;
  static const double hourHeight = 60.0;
  static const double leftColumnWidth = 56.0;

  final List<Task> tasks;
  final void Function(Task task) onToggleDone;
  final void Function(String id) onDelete;
  final void Function(Task task) onEdit;

  const DailyScheduleView({
    super.key,
    required this.tasks,
    required this.onToggleDone,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  State<DailyScheduleView> createState() => _DailyScheduleViewState();
}

class _DailyScheduleViewState extends State<DailyScheduleView> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
   
    _scrollController = ScrollController(
      initialScrollOffset: 8 * DailyScheduleView.hourHeight,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openTaskDetails(Task task) {
    showTaskDetailsSheet(
      context,
      task: task,
      onUpdated: () => setState(() {}),
    );
  }

  int _timeToMinutes(String time)
  {
    final parts= time.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  int _startMinutes(Task task) => _timeToMinutes(task.startTime!);

  int _endMinutes(Task task)
  {
    final int start = _startMinutes(task);
    final int rawEnd = task.endTime != null? _timeToMinutes(task.endTime!): start+60;
    final int validEnd = rawEnd <= start ? start + 60 : rawEnd;
    return validEnd.clamp(start+20,24*60);
  }

  Widget _buildSingleBlock({
    required Task task,
    required double left,
    required double width,
  }){
    final double top= _startMinutes(task).toDouble();
    final double height= (_endMinutes(task) - _startMinutes(task)).toDouble();
    final bool isWazne = task.category == TaskCategory.wazne;
    final Color bgColor = task.isDone
        ? Colors.grey.shade200
        :(isWazne?Colors.deepPurple:Colors.deepPurple.shade100);
    final Color borderColor = task.isDone
        ?Colors.grey.shade400
        :(isWazne?Colors.deepPurple.shade700:Colors.deepPurple.shade300);
    final Color textColor = task.isDone
        ?Colors.grey.shade600
        :(isWazne?Colors.white:Colors.deepPurple.shade900);
    
    return Positioned(
      top: top,
      left: left,
      width: width,
      height: height,
      child: GestureDetector(
        onTap: () => _openTaskDetails(task),
        onLongPress: () => widget.onEdit(task),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => widget.onToggleDone(task),
                child: Padding(
                  padding: const EdgeInsets.only(right: 5, top: 1),
                  child: Icon(
                    task.isDone
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 15,
                    color: textColor,
                  ),
                ),
              ),
              Expanded(
                child: height >= 42
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          Text(
                            '${task.startTime} - ${task.endTime ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10, color: textColor),
                          ),
                        ],
                      )
                    : Text(
                        '${task.startTime} ${task.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          decoration:
                              task.isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
              ),
              GestureDetector(
                onTap: () => widget.onDelete(task.id),
                child: Icon(Icons.close_rounded, size: 14, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
    
  }

  List<Widget> _buildTaskBlocks(List<Task> timedTasks, double maxWidth) {
    final sorted = List<Task>.from(timedTasks)
      ..sort((a, b) => _startMinutes(a).compareTo(_startMinutes(b)));

    final List<Widget> blocks = [];
    int i = 0;

    while (i < sorted.length) {

      final List<Task> group = [sorted[i]];
      int groupEnd = _endMinutes(sorted[i]);
      int j = i + 1;

      while (j < sorted.length && _startMinutes(sorted[j]) < groupEnd) {
        group.add(sorted[j]);
        final int nextEnd = _endMinutes(sorted[j]);
        if (nextEnd > groupEnd) groupEnd = nextEnd;
        j++;
      }

      final List<int> colEndTimes = [];
      final List<int> taskCols = [];

      for (final task in group) {
        final int start = _startMinutes(task);
        final int end = _endMinutes(task);
        int col = colEndTimes.indexWhere((endTime) => endTime <= start);

        if (col == -1) {
          col = colEndTimes.length;
          colEndTimes.add(end);
        } else {
          colEndTimes[col] = end;
        }
        taskCols.add(col);
      }

     
      final double colWidth = maxWidth / colEndTimes.length;
      for (int k = 0; k < group.length; k++) {
        blocks.add(
          _buildSingleBlock(
            task: group[k],
            left: taskCols[k] * colWidth,
            width: (colWidth - 3).clamp(20.0, maxWidth),
          ),
        );
      }

      i = j;
    }

    return blocks;
  }


  
  Widget _buildTimeline(BuildContext context, List<Task> timedTasks) {
    const double hourHeight = DailyScheduleView.hourHeight;
    const double leftWidth = DailyScheduleView.leftColumnWidth;
    final double totalHeight = DailyScheduleView.totalHours * hourHeight; 

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Plan godzinowy',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 300, 
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.deepPurple.shade200, width: 1.2),
          ),
          child: Stack(
            children: [
              SingleChildScrollView(
                controller: _scrollController,
                child: SizedBox(
                  height: totalHeight,
                  child: Stack(
                    children: [
                    
                      Positioned(
                        top: 0,
                        bottom: 0,
                        left: 0,
                        width: leftWidth,
                        child: Container(color: const Color(0xFFF5F3FF)),
                      ),

                     
                      for (int hour = 0; hour < DailyScheduleView.totalHours; hour++) ...[
                        Positioned(
                          top: hour * hourHeight,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 1,
                            color: Colors.deepPurple.shade200,
                          ),
                        ),
                        Positioned(
                          top: hour * hourHeight,
                          left: 0,
                          width: leftWidth,
                          height: hourHeight,
                          child: Center(
                            child: Text(
                              '$hour:00',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.deepPurple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        for (final quarter in [15, 30, 45])
                          Positioned(
                            top: hour * hourHeight + quarter,
                            left: leftWidth,
                            right: 0,
                            child: Container(
                              height: 1,
                              color: Colors.deepPurple.shade50,
                            ),
                          ),
                      ],

                    
                    Positioned(
                        top: 0,
                        bottom: 0,
                        left: leftWidth + 4,
                        right: 4,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Stack(
                              children: _buildTaskBlocks(
                                timedTasks,
                                constraints.maxWidth,
                              ),
                            );
                          },
                        ),
                      ),

                        Positioned(
                        top: 0,
                        bottom: 0,
                        left: leftWidth,
                        child: Container(
                          width: 1.2,
                          color: Colors.deepPurple.shade200,
                        ),
                      ),

                     
                    ],
                  ),
                ),
              ),

             
              if (timedTasks.isEmpty)
                IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F3FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Brak zadań z godziną',
                        style: TextStyle(
                          color: Colors.deepPurple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                
            ],
          ),
        ),
      ],
    );
  }


      Widget _buildUntimedList(BuildContext context, List<Task> untimedTasks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pozostałe zadania',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        if (untimedTasks.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'Brak pozostałych zadań.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          )
        else
                    ...untimedTasks.map((task) {
            final int doneSubs = task.subtasks.where((s) => s.isDone).length;
            final String subtitleText = task.subtasks.isEmpty
                ? task.category.label
                : '${task.category.label} • Podzadania: $doneSubs/${task.subtasks.length}';

            return Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  // Kliknięcie w sam checkbox przełącza wyłącznie isDone
                  leading: Checkbox(
                    value: task.isDone,
                    onChanged: (_) => widget.onToggleDone(task),
                  ),
                  // Zwykłe kliknięcie w wiersz otwiera okienko szczegółów
                  onTap: () => _openTaskDetails(task),
                  // Przytrzymanie palcem nadal otwiera edycję zadania
                  onLongPress: () => widget.onEdit(task),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      decoration:
                          task.isDone ? TextDecoration.lineThrough : null,
                      color: task.isDone ? Colors.grey : Colors.black87,
                    ),
                  ),
                  subtitle: Text(subtitleText),
                  trailing: IconButton(
                    tooltip: 'Usuń zadanie',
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
                    onPressed: () => widget.onDelete(task.id),
                  ),
                ),
                const Divider(height: 1),
              ],
            );
          }),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final timedTasks = widget.tasks.where((t) => t.startTime != null).toList();
    final untimedTasks = widget.tasks.where((t) => t.startTime == null).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTimeline(context, timedTasks),
        const SizedBox(height: 20),
        _buildUntimedList(context, untimedTasks),
      ],
    );
  }
}