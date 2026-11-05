import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:really/components/primary/empty_state.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/ally/others/home/job_in_progress.dart';
import 'package:really/screens/ally/others/home/job_pending.dart';
import 'package:really/screens/ally/others/home/freelancer_calendar.dart';
import 'package:really/screens/ally/others/home/notification.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/secondary/ad_carousel_banner.dart';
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "Welcome",
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          SvgPicture.asset(
                            'assets/icons/wave.svg',
                            width: 14,
                            height: 14,
                            colorFilter: ColorFilter.mode(
                              Theme.of(context).colorScheme.onSurfaceVariant,
                              BlendMode.srcIn,
                            ),
                          ),
                        ],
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
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('bookings')
                            .where('freelancerId',
                                isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                            .where('isRead', isEqualTo: false)
                            .snapshots(),
                        builder: (context, snap) {
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          final unread = snap.data?.docs.where((d) {
                                final data = d.data() as Map<String, dynamic>;
                                return data['lastMessageSenderId'] != uid;
                              }).length ??
                              0;
                          return InkWell(
                            onTap: () {
                              openNewScreen(context, const InboxScreen());
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  radius: 20,
                                  child: const Icon(Icons.chat_bubble_outline,
                                      color: ReallyColors.semiTransparent2,
                                      size: 20),
                                ),
                                if (unread > 0)
                                  Positioned(
                                    top: -2,
                                    right: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                          minWidth: 16, minHeight: 16),
                                      child: Text(
                                        unread > 9 ? '9+' : '$unread',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('notifications')
                            .where('userId',
                                isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                            .where('isRead', isEqualTo: false)
                            .snapshots(),
                        builder: (context, snapshot) {
                          bool hasUnread = snapshot.hasData && snapshot.data!.docs.isNotEmpty;
                          return InkWell(
                            onTap: () {
                              openNewScreen(context, const NotificationScreen());
                            },
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  radius: 20,
                                  child: const Icon(Icons.notifications_none,
                                      color: ReallyColors.semiTransparent2),
                                ),
                                if (hasUnread)
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Theme.of(context).scaffoldBackgroundColor, width: 2),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _buildExpirationBanner(),

              AdCarouselBanner(
                zipCode: context.read<AppProvider>().userZipCode ?? '',
                consumerView: 'freelancer',
              ),
              
              // Revenue Dashboard Card
              _buildRevenueDashboard(),

              const SizedBox(height: 30),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: List.generate(tabs.length, (index) {
                    final isSelected = index == selectedIndex;
                    return GestureDetector(
                      onTap: () => setState(() => selectedIndex = index),
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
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
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 30),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('freelancerId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    var docs = List.from(snapshot.data?.docs ?? []);

                    // Sort locally by completedAt or createdAt descending
                    docs.sort((a, b) {
                      final dataA = a.data() as Map<String, dynamic>;
                      final dataB = b.data() as Map<String, dynamic>;
                      final timeA = (dataA['completedAt'] as Timestamp?) ?? (dataA['createdAt'] as Timestamp?);
                      final timeB = (dataB['completedAt'] as Timestamp?) ?? (dataB['createdAt'] as Timestamp?);
                      if (timeA == null && timeB == null) return 0;
                      if (timeA == null) return 1;
                      if (timeB == null) return -1;
                      return timeB.compareTo(timeA); // Descending
                    });

                    // Filter locally based on selected tab
                    docs = docs.where((doc) {
                      final status = (doc.data() as Map<String, dynamic>)['status'] ?? '';
                      if (selectedIndex == 0) {
                        return status == 'Awaiting Approval';
                      } else if (selectedIndex == 1) {
                        return status == 'In Progress' || status == 'Pending Approval';
                      } else {
                        return status == 'Completed';
                      }
                    }).toList();

                    if (docs.isEmpty) {
                      String emptyTitle = "No Pending Jobs";
                      String emptySubtitle = "New service requests from brokers in your area will appear here in real time.";
                      if (selectedIndex == 1) {
                        emptyTitle = "No Active Jobs";
                        emptySubtitle = "Jobs you are currently working on will be displayed here.";
                      } else if (selectedIndex == 2) {
                        emptyTitle = "No Completed Jobs Yet";
                        emptySubtitle = "Once you finish service requests, your completed work history will be saved here.";
                      }

                      return EmptyStateWidget(
                        icon: Icons.work_outline_rounded,
                        title: emptyTitle,
                        subtitle: emptySubtitle,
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
                            final status = data['status'];
                            if (selectedIndex == 0) {
                              if (status == 'Pending Approval') {
                                openNewScreen(context,
                                    JobInProgressScreen(bookingId: bookingId));
                              } else {
                                openNewScreen(context,
                                    JobPendingScreen(bookingId: bookingId));
                              }
                            } else if (selectedIndex == 1 || selectedIndex == 2) {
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpirationBanner() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final dlExpiry = data['dlExpiryDate'] as Timestamp?;

        final now = DateTime.now();
        List<String> warnings = [];

        if (dlExpiry != null) {
          final diff = dlExpiry.toDate().difference(now).inDays;
          if (diff < 0) {
            warnings.add("Driver's License is expired!");
          } else if (diff <= 14) {
            warnings.add("Driver's License expires in $diff days.");
          }
        }

        if (warnings.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.red),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  warnings.join("\n"),
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
            gradient: LinearGradient(
              colors: [
                ReallyColors.deepBlue,
                ReallyColors.deepBlue.withValues(alpha: 0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
            ),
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
                      color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      "$completedJobs Jobs",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.surface,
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
                style: TextStyle(
                  color: Theme.of(context).colorScheme.surface,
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
                      color: Colors.white.withValues(alpha: 0.9),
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
