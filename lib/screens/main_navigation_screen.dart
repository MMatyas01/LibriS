import 'package:flutter/material.dart';

import '../widgets/bottom_navbar.dart';
import 'community_screen.dart';
import 'discover_screen.dart';
import 'home_screen.dart';
import 'my_library_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(onNavigateToTab: _onItemSelected),
      MyLibraryScreen(onNavigateToTab: _onItemSelected),
      DiscoverScreen(onNavigateToTab: _onItemSelected),
      const CommunityScreen(),
      const ProfileScreen(),
    ];
  }

  void _onItemSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: List<Widget>.generate(
          _screens.length,
          (int index) {
            return HeroMode(
              enabled: index == _selectedIndex,
              child: _screens[index],
            );
          },
        ),
      ),
      bottomNavigationBar: BottomNavbar(
        selectedIndex: _selectedIndex,
        onItemSelected: _onItemSelected,
      ),
    );
  }
}
