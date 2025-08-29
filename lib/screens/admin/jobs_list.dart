import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/admin/job_details.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class JobsListScreen extends StatefulWidget {
  const JobsListScreen({super.key});

  @override
  State<JobsListScreen> createState() => _JobsListScreenState();
}

class _JobsListScreenState extends State<JobsListScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Pending", "In progress", "Completed"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReallyColors.lightGray3,
      appBar: AppBar(
        title: const Text("Jobs", style: TextStyle(fontSize: 18),),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(tabs.length, (index) {
                  final isSelected = index == selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => selectedIndex = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8, horizontal: 16,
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
                              onTap: () => openNewScreen(context, const JobDetailsScreen()),
                            );
                          },
                        );
                      case 1: // In Progress
                        return ListView.builder(
                          itemCount: 4,
                          itemBuilder: (context, index) {
                            return FreelancerItemCard(status: "Awaiting approval",
                            onTap: () => openNewScreen(context, const JobDetailsScreen()),
                            );
                          },
                        );
                      case 2: // Completed
                        return ListView.builder(
                          itemCount: 2,
                          itemBuilder: (context, index) {
                            return FreelancerItemCard(status: "Approved",
                            onTap: () => openNewScreen(context, const JobDetailsScreen()),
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
