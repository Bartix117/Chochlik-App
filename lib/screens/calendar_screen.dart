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

   static const List<String> _weekDays = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'];

    static const List<String> _stringImages = [
    'assets/images/miesiac.png',
    'assets/images/miesiac2.png',
    'assets/images/miesiac3.png',
  ];

  // Współrzędne (x, y w skali 0.0..1.0) dla 31 lampek na 5 sznurkach każdego wariantu
  static const List<List<Offset>> _stringLayouts = [
    // Wariant 1: miesiac.png
    [
      Offset(0.11, 0.114), Offset(0.26, 0.104), Offset(0.42, 0.099), Offset(0.58, 0.097), Offset(0.74, 0.097), Offset(0.89, 0.100),
      Offset(0.11, 0.164), Offset(0.26, 0.174), Offset(0.42, 0.186), Offset(0.58, 0.199), Offset(0.74, 0.215), Offset(0.89, 0.233),
      Offset(0.11, 0.296), Offset(0.26, 0.300), Offset(0.42, 0.306), Offset(0.58, 0.312), Offset(0.74, 0.317), Offset(0.89, 0.320),
      Offset(0.11, 0.407), Offset(0.26, 0.433), Offset(0.42, 0.457), Offset(0.58, 0.479), Offset(0.74, 0.497), Offset(0.89, 0.510),
      Offset(0.10, 0.578), Offset(0.23, 0.592), Offset(0.36, 0.599), Offset(0.50, 0.602), Offset(0.64, 0.600), Offset(0.77, 0.596), Offset(0.90, 0.589),
    ],
    // Wariant 2: miesiac2.png
    [
      Offset(0.11, 0.105), Offset(0.26, 0.103), Offset(0.42, 0.105), Offset(0.58, 0.109), Offset(0.74, 0.115), Offset(0.89, 0.121),
      Offset(0.11, 0.182), Offset(0.26, 0.183), Offset(0.42, 0.186), Offset(0.58, 0.191), Offset(0.74, 0.198), Offset(0.89, 0.210),
      Offset(0.11, 0.293), Offset(0.26, 0.291), Offset(0.42, 0.291), Offset(0.58, 0.292), Offset(0.74, 0.292), Offset(0.89, 0.290),
      Offset(0.11, 0.393), Offset(0.26, 0.409), Offset(0.42, 0.422), Offset(0.58, 0.431), Offset(0.74, 0.437), Offset(0.89, 0.437),
      Offset(0.10, 0.589), Offset(0.23, 0.597), Offset(0.36, 0.596), Offset(0.50, 0.587), Offset(0.64, 0.573), Offset(0.77, 0.556), Offset(0.90, 0.536),
    ],
    // Wariant 3: miesiac3.png
    [
      Offset(0.11, 0.134), Offset(0.26, 0.119), Offset(0.42, 0.107), Offset(0.58, 0.098), Offset(0.74, 0.092), Offset(0.89, 0.089),
      Offset(0.11, 0.198), Offset(0.26, 0.193), Offset(0.42, 0.190), Offset(0.58, 0.189), Offset(0.74, 0.190), Offset(0.89, 0.195),
      Offset(0.11, 0.353), Offset(0.26, 0.338), Offset(0.42, 0.326), Offset(0.58, 0.315), Offset(0.74, 0.305), Offset(0.89, 0.292),
      Offset(0.11, 0.430), Offset(0.26, 0.434), Offset(0.42, 0.433), Offset(0.58, 0.429), Offset(0.74, 0.420), Offset(0.89, 0.408),
      Offset(0.10, 0.587), Offset(0.23, 0.597), Offset(0.36, 0.596), Offset(0.50, 0.588), Offset(0.64, 0.574), Offset(0.77, 0.557), Offset(0.90, 0.536),
    ],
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

    // Rysuje większą, czytelną lampkę dnia z numerem i skrótem dnia tygodnia
  Widget _buildLamp({
    required DateTime cellDate,
    required DateTime today,
    required Offset point,
    required double maxWidth,
    required double maxHeight,
  }) {
    const double tapSize = 82.0;
    final bool isPast = cellDate.isBefore(today);
    final bool isToday = cellDate.isAtSameMomentAs(today);
    final bool isLit = isPast || isToday;
    final String dayShort = _weekDays[cellDate.weekday - 1];

    return Positioned(
      left: point.dx * maxWidth - tapSize / 2,
      top: point.dy * maxHeight - tapSize / 2,
      width: tapSize,
      height: tapSize,
      child: GestureDetector(
        onTap: () => _openDayScreen(cellDate),
        child: Stack(
          alignment: Alignment.center,
          children: [
               if (isLit)
              Image.asset(
                'assets/images/dzien.png',
                width: tapSize,
                height: tapSize,
                fit: BoxFit.contain,
              )
            else
              // Czarna zgaszona lampka dla dni przyszłych
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF14111D),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white30, width: 1.2),
                ),
              ),
            if (isToday)
              // Wyraźna biała obwódka wyróżniająca dzisiejszy dzień
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
                        Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${cellDate.day}',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.0,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 4),
                    ],
                  ),
                ),
                Text(
                  dayShort,
                  style: const TextStyle(
                    fontSize: 9,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth =
        DateUtils.getDaysInMonth(_displayedMonth.year, _displayedMonth.month);
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    // Wybieramy 1 z 3 układów sznurków zależnie od numeru miesiąca
    final int layoutIndex = (_displayedMonth.month - 1) % _stringImages.length;
    final List<Offset> points = _stringLayouts[layoutIndex];
    final String monthTitle =
        '${_monthNames[_displayedMonth.month - 1]} ${_displayedMonth.year}';

    return Scaffold(
      backgroundColor: const Color(0xFF1C1629),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double maxW = constraints.maxWidth;
          final double maxH = constraints.maxHeight;

          return Stack(
            children: [
              // 1. Tło: drzewo na cały ekran (BoxFit.fill, żeby zgadzało się ze sznurkami)
              Positioned.fill(
                child: Image.asset(
                  'assets/images/drzewo.jpg',
                  fit: BoxFit.fill,
                ),
              ),
              // 2. Nakładka: czarne sznurki dla bieżącego miesiąca
              Positioned.fill(
                child: Image.asset(
                  _stringImages[layoutIndex],
                  fit: BoxFit.fill,
                ),
              ),
              // 3. Lampki dla każdego dnia miesiąca zawieszone dokładnie na sznurkach
              for (int day = 1; day <= daysInMonth; day++)
                _buildLamp(
                  cellDate: DateTime(
                    _displayedMonth.year,
                    _displayedMonth.month,
                    day,
                  ),
                  today: today,
                  point: points[day - 1],
                  maxWidth: maxW,
                  maxHeight: maxH,
                ),
              // 4. Przełącznik miesięcy na pniu drzewa u dołu ekranu
              Positioned(
                left: 28,
                right: 28,
                bottom: 48,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC1E1633),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.deepPurple.shade200,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        tooltip: 'Poprzedni miesiąc',
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => _changeMonth(-1),
                      ),
                      Text(
                        monthTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Następny miesiąc',
                        icon: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => _changeMonth(1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
