import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/ally/others/home/job_in_progress.dart';
import 'package:really/screens/ally/others/home/job_pending.dart';
import 'package:really/screens/ally/others/home/notification.dart';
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
                      const Text(
                        "Welcome 👋",
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.read<AppProvider>().userName,
                        style: const TextStyle(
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
              const SizedBox(height: 20),

              // Revenue Dashboard Card
              _buildRevenueDashboard(),

              const SizedBox(height: 30),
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

  Widget _buildRevenueDashboard() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('freelancerId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'Completed')
          .snapshots(),
      builder: (context, snapshot) {
        double totalRevenue = 0.0;
        int completedJobs = 0;

        if (snapshot.hasData) {
          completedJobs = snapshot.data!.docs.length;
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final price = data['servicePrice'];
            if (price != null) {
              totalRevenue +=
                  (price is int) ? price.toDouble() : (price as double? ?? 0.0);
            }
          }
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [ReallyColors.deepBlue, ReallyColors.softBlueGrey],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: ReallyColors.deepBlue.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Total Revenue",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "$completedJobs Jobs",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                "\$${totalRevenue.toStringAsFixed(2)}",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.trending_up,
                      color: Colors.greenAccent, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    "From completed jobs",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
