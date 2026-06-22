import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/billings.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/home.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/settings.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/calendar.dart';
import 'package:really/utils/really_colors.dart';

class SignWranglerBottomTabsScreen extends StatefulWidget {
  final int tabIndex;
  const SignWranglerBottomTabsScreen({this.tabIndex = 0, super.key});
  @override
  State<SignWranglerBottomTabsScreen> createState() =>
      _SignWranglerBottomTabsScreenState();
}

class _SignWranglerBottomTabsScreenState
    extends State<SignWranglerBottomTabsScreen> {
  int currentIndex = 0;
  late final List<Widget> screens;
  @override
  void initState() {
    super.initState();
    currentIndex = widget.tabIndex;
    screens = [
      HomeScreen(),
      const WranglerCalendarScreen(),
      BillingsScreen(),
      SettingsScreen(),
    ];
  }

  BottomNavigationBarItem buildNavItem({
    String? assetPath,
    IconData? iconData,
    required String label,
    required int index,
  }) {
    return BottomNavigationBarItem(
      icon: assetPath != null
          ? SvgPicture.asset(
              assetPath,
              height: 30,
              width: 30,
              colorFilter: ColorFilter.mode(
                currentIndex == index
                    ? ReallyColors.deepBlue2
                    : Theme.of(context).iconTheme.color!,
                BlendMode.srcIn,
              ),
            )
          : Icon(
              iconData,
              size: 30,
              color: currentIndex == index
                  ? ReallyColors.deepBlue2
                  : Theme.of(context).iconTheme.color!,
            ),
      label: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        height: 100,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.05),
              width: 0.5,
            ),
          ),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: currentIndex,
          selectedItemColor: ReallyColors.deepBlue2,
          unselectedItemColor: Theme.of(context).iconTheme.color!,
          selectedLabelStyle:
              const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          onTap: (index) {
            setState(() => currentIndex = index);
          },
          items: [
            buildNavItem(
              iconData: Icons.home_outlined,
              label: 'Home',
              index: 0,
            ),
            buildNavItem(
              iconData: Icons.calendar_month_outlined,
              label: 'Calendar',
              index: 1,
            ),
            buildNavItem(
              iconData: Icons.payments_outlined,
              label: 'Billings',
              index: 2,
            ),
            buildNavItem(
              iconData: Icons.settings_outlined,
              label: 'Settings',
              index: 3,
            ),
          ],
        ),
      ),
    );
  }
}
