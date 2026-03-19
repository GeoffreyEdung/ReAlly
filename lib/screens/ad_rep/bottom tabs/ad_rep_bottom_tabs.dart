import 'package:flutter/material.dart';
import 'package:really/screens/ad_rep/dashboard.dart';
import 'package:really/screens/ally/others/settings/settings.dart';
import 'package:really/utils/really_colors.dart';

class AdRepBottomTabsScreen extends StatefulWidget {
  const AdRepBottomTabsScreen({super.key});

  @override
  State<AdRepBottomTabsScreen> createState() => _AdRepBottomTabsScreenState();
}

class _AdRepBottomTabsScreenState extends State<AdRepBottomTabsScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const AdRepDashboardScreen(),
    const SettingsScreen(userRole: "Ad Sales Rep"),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: ReallyColors.primaryOrange,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
