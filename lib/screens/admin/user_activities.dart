import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/user_activities_item_card.dart';
import 'package:really/screens/ally/others/home/job_in_progress.dart';
import 'package:really/screens/ally/others/home/job_pending.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class UserActivitiesScreen extends StatefulWidget {
  UserActivitiesScreen({super.key});

  @override
  State<UserActivitiesScreen> createState() => _UserActivitiesScreenState();

  final List<Map<String, String>> photographers = [
    {
      "name": "John Kully",
      "jobsCompleted": "4",
      "totalEarned": "\$200",
      "ongoingJob": "Yes",
      "image": Images.photographer1,
    },
    {
      "name": "James Smith",
      "jobsCompleted": "4",
      "totalEarned": "\$200",
      "ongoingJob": "Yes",
      "image": Images.photographer2,
    },
    {
      "name": "Kassi Smith",
      "jobsCompleted": "4",
      "totalEarned": "\$200",
      "ongoingJob": "Yes",
      "image": Images.photographer3,
    },
    {
      "name": "James Smith",
      "jobsCompleted": "4",
      "totalEarned": "\$200",
      "ongoingJob": "Yes",
      "image": Images.photographer4,
    },
  ];
}

class _UserActivitiesScreenState extends State<UserActivitiesScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Agents", "Photographer", "Installer"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        title: const Text("User activities", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tab Switcher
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

              // Content
              Expanded(
                child: Builder(
                  builder: (_) {
                    final photographers = widget.photographers;

                    switch (selectedIndex) {
                      case 0:
                        return ListView.builder(
                          itemCount: photographers.length,
                          itemBuilder: (context, index) {
                            final photographer = photographers[index];
                            return UserActivitiesItemCard(
                              name: photographer["name"]!,
                              jobsCompleted: photographer["jobsCompleted"]!,
                              totalEarned: photographer["totalEarned"]!,
                              ongoingJob: photographer["ongoingJob"]!,
                              imagePath: photographer["image"]!,
                              onTap: () => openNewScreen(
                                  context, const JobPendingScreen()),
                              statusColor: ReallyColors.semiTransparent2,
                            );
                          },
                        );
                      case 1:
                        return ListView.builder(
                          itemCount: photographers.length,
                          itemBuilder: (context, index) {
                            final photographer = photographers[index];
                            return UserActivitiesItemCard(
                              name: photographer["name"]!,
                              jobsCompleted: photographer["jobsCompleted"]!,
                              totalEarned: photographer["totalEarned"]!,
                              ongoingJob: photographer["ongoingJob"]!,
                              imagePath: photographer["image"]!,
                              onTap: () => openNewScreen(
                                  context, const JobInProgressScreen()),
                              statusColor: ReallyColors.semiTransparent2,
                            );
                          },
                        );
                      case 2:
                        return ListView.builder(
                          itemCount: photographers.length,
                          itemBuilder: (context, index) {
                            final photographer = photographers[index];
                            return UserActivitiesItemCard(
                              name: photographer["name"]!,
                              jobsCompleted: photographer["jobsCompleted"]!,
                              totalEarned: photographer["totalEarned"]!,
                              ongoingJob: photographer["ongoingJob"]!,
                              imagePath: photographer["image"]!,
                              onTap: () => openNewScreen(
                                  context, const JobInProgressScreen()),
                              statusColor: ReallyColors.semiTransparent2,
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
