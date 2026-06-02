import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/sign_wrangler/others/home/job_in_progress.dart';
import 'package:really/screens/sign_wrangler/others/home/job_pending.dart';
import 'package:really/screens/sign_wrangler/others/home/notification.dart';
import 'package:really/screens/ally/others/home/freelancer_calendar.dart';
import 'package:really/screens/sign_wrangler/others/home/wrangler_job_board.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/primary/ad_banner.dart';
import 'package:really/screens/common/inbox_screen.dart';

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
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.read<AppProvider>().userName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      InkWell(
                        onTap: () {
                          openNewScreen(
                              context, const WranglerJobBoardScreen());
                        },
                        child: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainerHighest,
                          radius: 20,
                          child: const Icon(Icons.work_outline,
                              color: ReallyColors.semiTransparent2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          openNewScreen(
                              context, const FreelancerBookingOverviewScreen());
                        },
                        child: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainerHighest,
                          radius: 20,
                          child: const Icon(Icons.calendar_month_outlined,
                              color: ReallyColors.semiTransparent2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          openNewScreen(context, const InboxScreen());
                        },
                        child: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainerHighest,
                          radius: 20,
                          child: const Icon(Icons.chat_bubble_outline,
                              color: ReallyColors.semiTransparent2, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          openNewScreen(context, NotificationScreen());
                        },
                        child: CircleAvatar(
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainerHighest,
                          radius: 20,
                          child: const Icon(Icons.notifications_none,
                              color: ReallyColors.semiTransparent2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('freelancerId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .where('status',
                          isEqualTo: selectedIndex == 0
                              ? 'Awaiting Approval'
                              : selectedIndex == 1
                                  ? 'In Progress'
                                  : 'Completed')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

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
                        final data = docs[index].data() as Map<String, dynamic>;
                        return FreelancerItemCard(
                          type: data['serviceTitle'] ?? "Untitled Job",
                          address: data['serviceAddress'] ?? "No Address",
                          price:
                              "\$${(data['servicePrice'] ?? 0).toStringAsFixed(2)}",
                          status: data['status'] ?? "Unknown",
                          onTap: () {
                            final bookingId = docs[index].id;
                            if (selectedIndex == 0) {
                              openNewScreen(context,
                                  JobPendingScreen(bookingId: bookingId));
                            } else if (selectedIndex == 1) {
                              openNewScreen(context,
                                  JobInProgressScreen(bookingId: bookingId));
                            }
                          },
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              const AdBanner(),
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
            final price = data['payoutAmount'] ?? data['servicePrice'];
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
              colors: [
                ReallyColors.deepBlue,
                ReallyColors.primaryOrange,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: ReallyColors.deepBlue.withValues(alpha: 0.3),
                blurRadius: 15,
                offset: const Offset(0, 8),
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
                    "Earnings summary",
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
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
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
            ],
          ),
        );
      },
    );
  }
}
