import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/components/secondary/for-agents/item_card.dart';
import 'package:really/screens/admin/bookings.dart';
import 'package:really/screens/admin/inventory.dart';
import 'package:really/screens/admin/jobs_list.dart';
import 'package:really/screens/admin/revenue.dart';
import 'package:really/screens/admin/user_activities.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome 👋",
                        style: TextStyle(fontSize: 12),
                      ),
                      SizedBox(height: 4),
                      Text(
                        context.read<AppProvider>().userName,
                        style: TextStyle(
                          fontSize: 14,
                          color: ReallyColors.softBlueGrey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => showSignOutDialog(context),
                    child: CircleAvatar(
                      backgroundColor: ReallyColors.lightGray3,
                      radius: 20,
                      child: Image.asset(Images.signOut),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatBox("Jobs", "3", () {
                    openNewScreen(context, JobsListScreen());
                  }),
                  _buildStatBox("Users", "7"),
                  _buildStatBox("Revenue", "\$2,222"),
                ],
              ),
              const SizedBox(height: 50),
              Text(
                "Dashboard",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              FunctionButton(
                label: "Bookings",
                onPressed: () {
                  openNewScreen(context, BookingsScreen());
                },
              ),
              FunctionButton(
                label: "User Activities",
                onPressed: () {
                  openNewScreen(context, UserActivitiesScreen());
                },
              ),
              FunctionButton(
                label: "Revenue",
                onPressed: () {
                  openNewScreen(context, RevenueScreen());
                },
              ),
              FunctionButton(
                label: "Inventory",
                onPressed: () {
                  openNewScreen(context, InventoryScreen());
                },
              ),
              const SizedBox(height: 20),
              Text(
                "Recently viewed",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 400,
                child: ListView.builder(
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    return AgentItemCard();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, [VoidCallback? onTap]) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 110,
          width: MediaQuery.of(context).size.width / 3,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: ReallyColors.softBlueGrey2,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
