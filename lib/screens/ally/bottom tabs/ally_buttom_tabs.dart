import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:really/screens/ally/bottom%20tabs/billings.dart';
import 'package:really/screens/ally/bottom%20tabs/home.dart';
import 'package:really/screens/ally/bottom%20tabs/settings.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class AllyBottomTabsScreen extends StatefulWidget {
  final int tabIndex;
  const AllyBottomTabsScreen({this.tabIndex = 0, super.key});
  @override
  State<AllyBottomTabsScreen> createState() => _AllyBottomTabsScreenState();
}

class _AllyBottomTabsScreenState extends State<AllyBottomTabsScreen> {
  int currentIndex = 0;
  late final List<Widget> screens;
  @override
  void initState() {
    super.initState();
    currentIndex = widget.tabIndex;
    screens = [
      HomeScreen(),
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
        colorFilter: ColorFilter.mode(
          currentIndex == index ? ReallyColors.deepBlue2 : Colors.black,
          BlendMode.srcIn,
        ),
      ),
      label: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            assetPath: Images.billings,
            index: 1,
            height: 50,
            width: 50,
          ),
          buildNavItem(
            assetPath: Images.settings,
            index: 2,
            height: 50,
            width: 50,
          ),
        ],
      ),
    );
  }
}
