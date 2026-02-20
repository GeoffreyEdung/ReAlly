import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/user_activities_item_card.dart';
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
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('userType',
                          isEqualTo: tabs[selectedIndex] == 'Photographer'
                              ? 'Photographer'
                              : tabs[selectedIndex] == 'Installer'
                                  ? 'Sign Wrangler'
                                  : 'Ally')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No users found",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        return UserActivitiesItemCard(
                          name: data['fullName'] ?? "Unknown",
                          jobsCompleted:
                              (data['jobsCompleted'] ?? 0).toString(),
                          totalEarned:
                              "\$${(data['totalEarned'] ?? 0).toStringAsFixed(0)}",
                          ongoingJob:
                              (data['hasOngoingJob'] ?? false) ? "Yes" : "No",
                          imagePath:
                              Images.photographer1, // Default placeholder
                          onTap: () {
                            // Navigation logic can be refined later if needed
                          },
                          statusColor: ReallyColors.semiTransparent2,
                        );
                      },
                    );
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
