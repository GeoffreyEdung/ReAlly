import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/sign_wrangler/others/home/job_in_progress.dart';
import 'package:really/screens/sign_wrangler/others/home/job_pending.dart';
import 'package:really/screens/sign_wrangler/others/home/notification.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Pending", "In progress", "Completed"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 50, 20, 10),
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
                    onTap: () {
                      openNewScreen(context, NotificationScreen());
                    },
                    child: const CircleAvatar(
                      backgroundColor: ReallyColors.lightGray3,
                      radius: 20,
                      child: Icon(Icons.notifications_none,
                          color: ReallyColors.semiTransparent2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 70),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(tabs.length, (index) {
                  final isSelected = index == selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => selectedIndex = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? ReallyColors.softBlueGrey2
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        tabs[index],
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 30),
              Expanded(
                child: Builder(
                  builder: (_) {
                    switch (selectedIndex) {
                      case 0: // Pending
                        return ListView.builder(
                          itemCount: 3,
                          itemBuilder: (context, index) {
                            return FreelancerItemCard(
                              onTap: () => openNewScreen(
                                  context, const JobPendingScreen()),
                            );
                          },
                        );
                      case 1: // In Progress
                        return ListView.builder(
                          itemCount: 4,
                          itemBuilder: (context, index) {
                            return FreelancerItemCard(
                              status: "Awaiting approval",
                              onTap: () => openNewScreen(
                                  context, const JobInProgressScreen()),
                            );
                          },
                        );
                      case 2: // Completed
                        return ListView.builder(
                          itemCount: 2,
                          itemBuilder: (context, index) {
                            return const FreelancerItemCard(
                              status: "Completed",
                            );
                          },
                        );
                      default:
                        return const Center(
                          child: Text(
                            "No jobs available",
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
