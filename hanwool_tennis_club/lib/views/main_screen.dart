import 'package:flutter/material.dart';
import 'tournament/tournament_list_screen.dart';
import 'member/member_list_screen.dart';
import 'stats/all_time_stats_screen.dart';
import 'settings_screen.dart'; // Import the settings screen

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = <Widget>[
    const MemberListScreen(), // Member
    const TournamentListScreen(), // Tournament
    const AllTimeStatsScreen(), // Overall Stats
    const SettingsScreen(), // Settings
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.people), label: '멤버'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events), label: '대회'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: '종합 통계'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings), // Settings icon
            label: '설정',
          ),
        ],
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType
            .fixed, // Added to ensure all labels are visible
      ),
    );
  }
}
