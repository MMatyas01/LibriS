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
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  final List<int> _tabHistory = <int>[0];
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _screens = <Widget>[
      HomeScreen(onNavigateToTab: _onItemSelected),
      MyLibraryScreen(onNavigateToTab: _onItemSelected),
      DiscoverScreen(onNavigateToTab: _onItemSelected),
      const CommunityScreen(),
      const ProfileScreen(),
    ];
  }

  void _onItemSelected(int index) {
    if (index == _selectedIndex) {
      return;
    }

    setState(() {
      _selectedIndex = index;

      if (_tabHistory.isEmpty || _tabHistory.last != index) {
        _tabHistory.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tabHistory.length <= 1,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }

        if (_tabHistory.length > 1) {
          setState(() {
            _tabHistory.removeLast();
            _selectedIndex = _tabHistory.last;
          });
        }
      },
      child: Scaffold(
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
      ),
    );
  }
}
