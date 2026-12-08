import 'package:flutter/material.dart';

import '../widgets/bottom_navbar.dart';
import 'home_screen.dart';
import 'my_library_screen.dart';
import 'profile_screen.dart';
import 'discover_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  
  // ÚJ: A tab-ok előzménye (verem)
  final List<int> _tabHistory = <int>[0]; // Kezdetben a Home (0) van benne

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(onNavigateToTab: _onItemSelected),
      MyLibraryScreen(onNavigateToTab: _onItemSelected),
      DiscoverScreen(onNavigateToTab: _onItemSelected),
      const _PlaceholderScreen(title: 'Community'),
      const ProfileScreen(),
    ];
  }

  void _onItemSelected(int index) {
    if (index == _selectedIndex) return; // Ha ugyanarra a tab-ra kattintunk, ne csináljunk semmit

    setState(() {
      _selectedIndex = index;
      // Ha a tab még nem szerepel a verem tetején, hozzáadjuk
      if (_tabHistory.isEmpty || _tabHistory.last != index) {
        _tabHistory.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tabHistory.length <= 1, // Csak akkor engedjük ki, ha nincs több előzmény
      onPopInvoked: (didPop) {
        if (didPop) return;

        // Ha van előzmény, visszalépünk az előző tabra
        if (_tabHistory.length > 1) {
          setState(() {
            _tabHistory.removeLast(); // Kivesszük az aktuális tabot
            _selectedIndex = _tabHistory.last; // Visszaállítjuk az előzőre
          });
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: _screens,
        ),
        bottomNavigationBar: BottomNavbar(
          selectedIndex: _selectedIndex,
          onItemSelected: _onItemSelected,
        ),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  final String title;

  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}