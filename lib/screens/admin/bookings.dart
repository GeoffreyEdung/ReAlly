import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/bookings_item_card.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart'; // <- this is BookingsItemCard
import 'package:really/screens/freelancer/others/home/job_in_progress.dart';
import 'package:really/screens/freelancer/others/home/job_pending.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class BookingsScreen extends StatefulWidget {
  BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();

  final List<Map<String, String>> photographers = [
    {
      "name": "John Kully",
      "status": "Active",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer1,
    },
    {
      "name": "James Smith",
      "status": "Inactive",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer2,
    },
    {
      "name": "Kassi Smith",
      "status": "Ongoing",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer3,
    },
    {
      "name": "James Smith",
      "status": "Photography",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer4,
    },
  ];
}

class _BookingsScreenState extends State<BookingsScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Photographer", "Installer"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        title: const Text("Bookings", style: TextStyle(fontSize: 18)),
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
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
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
                      case 0: // Photographer Jobs
                        return ListView.builder(
                          itemCount: photographers.length,
                          itemBuilder: (context, index) {
                            final photographer = photographers[index];
                            return BookingsItemCard(
                              name: photographer["name"]!,
                              status: "pending",
                              fee: photographer["fee"]!,
                              tags: photographer["tags"]!,
                              imagePath: photographer["image"]!,
                              onTap: () => openNewScreen(context, const JobPendingScreen()),
                              statusColor: Colors.red,
                            );
                          },
                        );
                      case 1: // Installer Jobs
                        return ListView.builder(
                          itemCount: photographers.length,
                          itemBuilder: (context, index) {
                            final photographer = photographers[index];
                            return BookingsItemCard(
                              name: photographer["name"]!,
                              status: "Successful",
                              fee: photographer["fee"]!,
                              tags: photographer["tags"]!,
                              imagePath: photographer["image"]!,
                              onTap: () => openNewScreen(context, const JobInProgressScreen()),
                              statusColor: Colors.green,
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
