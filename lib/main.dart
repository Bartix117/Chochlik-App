import 'package:flutter/material.dart';

import 'screens/calendar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/study_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async{
  // Zapewnia gotowość powiązań Fluttera przed użyciem bazy SQLite i SharedPreferences
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chochlik App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Kontroler PageView: startujemy na stronie 0 (HomeScreen),
  // a kalendarz znajduje się na stronie 1 (po prawej stronie ekranu głównego)
  final PageController _pageController = PageController(initialPage: 0);
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // PageView łączy ekran główny (indeks 0, startowy) z ekranem kalendarza (indeks 1, po prawej).
    return PageView(
      controller: _pageController,
      onPageChanged: (index) {
        setState(() {
          _currentPage = index;
        });
      },
      children: [
        HomeScreen(
          isActive: _currentPage == 0,
          onOpenStudy: () {
            _pageController.animateToPage(
              2,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
            );
          },
        ),
        const CalendarScreen(),
        StudyScreen(
          onExit: () {
            _pageController.animateToPage(
              0,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
            );
          },
        ),
      ],
    );
  }
}
