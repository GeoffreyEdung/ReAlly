import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:rxdart/rxdart.dart';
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
  final List<String> tabStatuses = [
    "Awaiting Approval",
    "In Progress",
    "Completed"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          "Jobs",
          style: TextStyle(fontSize: 18),
        ),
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
                child: StreamBuilder<List<QuerySnapshot>>(
                  stream: Rx.combineLatest2<QuerySnapshot, QuerySnapshot, List<QuerySnapshot>>(
                    FirebaseFirestore.instance
                        .collection('bookings')
                        .where('status', isEqualTo: tabStatuses[selectedIndex])
                        .snapshots(),
                    FirebaseFirestore.instance
                        .collection('signJobs')
                        .where('status', isEqualTo: tabStatuses[selectedIndex] == "Awaiting Approval" ? "open" : (tabStatuses[selectedIndex] == "Completed" ? "completed" : "in_progress"))
                        .snapshots(),
                    (a, b) => [a, b],
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = [];
                    if (snapshot.hasData) {
                      docs.addAll(snapshot.data![0].docs);
                      docs.addAll(snapshot.data![1].docs);
                      docs.sort((a, b) {
                        final ta = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                        final tb = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                        if (ta == null && tb == null) return 0;
                        if (ta == null) return 1;
                        if (tb == null) return -1;
                        return tb.compareTo(ta);
                      });
                    }

                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No jobs available",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final isSignJob = doc.reference.parent.id == 'signJobs';
                        
                        return FreelancerItemCard(
                          type: isSignJob ? (data['jobType'] ?? "Sign Job") : (data['serviceTitle'] ?? "Untitled Job"),
                          address: data['serviceAddress'] ?? data['address'] ?? "No Address",
                          price: isSignJob 
                              ? "\$${(data['charge'] ?? 0).toStringAsFixed(2)}"
                              : "\$${(data['servicePrice'] ?? 0).toStringAsFixed(2)}",
                          status: data['status'] ?? "Unknown",
                          onTap: () {
                            if (isSignJob) {
                              // We don't have a signJob details screen for admin yet
                              EasyLoading.showInfo("Sign Job: ${data['address']}");
                            } else {
                              openNewScreen(
                                context,
                                JobDetailsScreen(bookingId: doc.id),
                              );
                            }
                          },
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
