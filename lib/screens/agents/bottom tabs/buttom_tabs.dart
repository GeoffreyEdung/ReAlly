import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:really/screens/agents/bottom%20tabs/billings.dart';
import 'package:really/screens/agents/bottom%20tabs/booking_overview.dart';
import 'package:really/screens/agents/bottom%20tabs/home.dart';
import 'package:really/screens/agents/bottom%20tabs/settings.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class AgentsBottomTabsScreen extends StatefulWidget {
  final int tabIndex;

  const AgentsBottomTabsScreen({this.tabIndex = 0, super.key});

  @override
  State<AgentsBottomTabsScreen> createState() => _AgentsBottomTabsScreenState();
}

class _AgentsBottomTabsScreenState extends State<AgentsBottomTabsScreen> {
  int currentIndex = 0;
  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.tabIndex;
    screens = [
      const HomeScreen(),
      const BookingOverviewScreen(),
      BillingsScreen(),
      SettingsScreen(),
    ];
  }

  BottomNavigationBarItem buildNavItem({
    required String assetPath,
    required int index,
    required double height,
    required double width,
  }) {
    return BottomNavigationBarItem(
      icon: SvgPicture.asset(
        assetPath,
        height: height,
        width: width,
        color: currentIndex == index ? ReallyColors.deepBlue2 : Colors.black,
      ),
      label: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: ReallyColors.lightGray2,
        selectedItemColor: ReallyColors.deepBlue,
        unselectedItemColor: Colors.black,
        iconSize: 30,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        currentIndex: currentIndex,
        onTap: (index) {
          setState(() => currentIndex = index);
        },
        items: [
          buildNavItem(
            assetPath: Images.home,
            index: 0,
            height: 50,
            width: 50,
          ),
          buildNavItem(
            assetPath: Images.bookings,
            index: 1,
            height: 50,
            width: 50,
          ),
          buildNavItem(
            assetPath: Images.billings,
            index: 2,
            height: 50,
            width: 50,
          ),
          buildNavItem(
            assetPath: Images.settings,
            index: 3,
            height: 50,
            width: 50,
          ),
        ],
      ),
    );
  }
}
