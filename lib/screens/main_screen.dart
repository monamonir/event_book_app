import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'bookings_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  /// Bumped when switching back to Home so it reloads catalog (incl. Firestore events).
  int _homeVisitVersion = 0;

  /// Reload Bookings tab list whenever user selects it (IndexedStack keeps state alive).
  final GlobalKey<BookingsScreenState> _bookingsKey = GlobalKey<BookingsScreenState>();

  void _onTabTapped(int index) {
    // Dismiss keyboard whenever the user switches tabs
    FocusManager.instance.primaryFocus?.unfocus();
    if (!mounted) return;
    final prev = _currentIndex;
    if (index == 0 && prev != 0) {
      setState(() {
        _homeVisitVersion++;
        _currentIndex = index;
      });
      return;
    }
    setState(() => _currentIndex = index);
    if (index == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _bookingsKey.currentState?.refresh();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Must be true so keyboard pushes content up on every screen
      resizeToAvoidBottomInset: true,
      body: IndexedStack(
        index: _currentIndex,
        sizing: StackFit.expand,
        children: [
          HomeScreen(homeVisitVersion: _homeVisitVersion),
          BookingsScreen(key: _bookingsKey),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        selectedItemColor: const Color(0xFF6C63FF),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_outline),
            activeIcon: Icon(Icons.bookmark_rounded),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
