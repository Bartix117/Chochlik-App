import 'package:flutter/material.dart';
import 'day_tasks_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  // Aktualnie wyświetlany miesiąc (zawsze ustawiony na 1. dzień miesiąca)
  DateTime _displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );

  static const List<String> _monthNames = [
    'Styczeń',
    'Luty',
    'Marzec',
    'Kwiecień',
    'Maj',
    'Czerwiec',
    'Lipiec',
    'Sierpień',
    'Wrzesień',
    'Październik',
    'Listopad',
    'Grudzień',
  ];

  static const List<String> _weekDays = [
    'Pn',
    'Wt',
    'Śr',
    'Cz',
    'Pt',
    'So',
    'Nd',
  ];

  // Zmienia wyświetlany miesiąc o -1 (poprzedni) lub +1 (następny)
  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
        1,
      );
    });
  }

  // Po kliknięciu dnia otwiera pełnoekranowy widok zadań dla tej daty
  void _openDayScreen(DateTime date) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DayTasksScreen(selectedDate: date),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth =
        DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    // Liczba pustych kratek przed 1. dniem miesiąca (poniedziałek = 1, niedziela = 7)
    final int emptySlots =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday - 1;
    final int totalGridItems = emptySlots + daysInMonth;

    final String monthTitle =
        '${_monthNames[_displayedMonth.month - 1]} ${_displayedMonth.year}';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3FF),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              // TYMCZASOWY KWADRAT
              child: Container(
                color: const Color(0xFFF5F3FF),
                child: const Center(
                  child: Text(
                    'TŁO KALENDARZA (1080×2400 px)',
                    style: TextStyle(
                      color: Colors.black26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // DOCELOWA GRAFIKA
              // child: Image.asset('assets/images/tlo_kalendarz.png', fit: BoxFit.cover),
            ),
            Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Container(
                  padding: const EdgeInsets.all(16),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Poprzedni miesiąc',
                            // TYMCZASOWY KWADRAT
                            icon: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Text(
                                  '<',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                              ),
                            ),
                            // DOCELOWA GRAFIKA
                            // icon: Image.asset('assets/images/strzalka_lewo.png', width: 32, height: 32),
                            onPressed: () => _changeMonth(-1),
                          ),
                          Text(
                            monthTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            tooltip: 'Następny miesiąc',
                            // TYMCZASOWY KWADRAT
                            icon: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: Text(
                                  '>',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                              ),
                            ),
                            // DOCELOWA GRAFIKA
                            // icon: Image.asset('assets/images/strzalka_prawo.png', width: 32, height: 32),
                            onPressed: () => _changeMonth(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: _weekDays.map((dayName) {
                          return Expanded(
                            child: Center(
                              child: Text(
                                dayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: totalGridItems,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.0,
                        ),
                        itemBuilder: (context, index) {
                          if (index < emptySlots) {
                            return const SizedBox.shrink();
                          }

                          final int day = index - emptySlots + 1;
                          final DateTime cellDate = DateTime(
                            _displayedMonth.year,
                            _displayedMonth.month,
                            day,
                          );

                          return GestureDetector(
                            onTap: () => _openDayScreen(cellDate),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.deepPurple.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  '$day',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
