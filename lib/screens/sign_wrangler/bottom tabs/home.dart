import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/empty_state.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/screens/sign_wrangler/others/home/job_in_progress.dart';
import 'package:really/screens/sign_wrangler/others/home/job_pending.dart';
import 'package:really/screens/sign_wrangler/others/home/notification.dart';
import 'package:really/screens/ally/others/home/freelancer_calendar.dart';
import 'package:really/screens/sign_wrangler/others/home/wrangler_job_board.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/secondary/ad_carousel_banner.dart';
import 'package:really/screens/common/inbox_screen.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Pending", "In progress", "Submitted"];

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
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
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
                      StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('signJobs')
                              .where('status', isEqualTo: 'open')
                              .snapshots(),
                          builder: (context, snapshot) {
                            bool hasOpenJobs = snapshot.hasData &&
                                snapshot.data!.docs.isNotEmpty;
                            return InkWell(
                              onTap: () {
                                openNewScreen(
                                    context, const WranglerJobBoardScreen());
                              },
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                    radius: 20,
                                    child: const Icon(Icons.work_outline,
                                        color: ReallyColors.semiTransparent2),
                                  ),
                                  if (hasOpenJobs)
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
                                              color: Theme.of(context)
                                                  .scaffoldBackgroundColor,
                                              width: 2),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          openNewScreen(
                              context, const FreelancerBookingOverviewScreen());
                        },
                        child: CircleAvatar(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          radius: 20,
                          child: const Icon(Icons.calendar_month_outlined,
                              color: ReallyColors.semiTransparent2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('signJobs')
                            .where('wranglerId',
                                isEqualTo:
                                    FirebaseAuth.instance.currentUser?.uid)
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
                                isEqualTo:
                                    FirebaseAuth.instance.currentUser?.uid)
                            .where('isRead', isEqualTo: false)
                            .snapshots(),
                        builder: (context, snapshot) {
                          bool hasUnread = snapshot.hasData &&
                              snapshot.data!.docs.isNotEmpty;
                          return InkWell(
                            onTap: () {
                              openNewScreen(
                                  context, const NotificationScreen());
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
                                            color: Theme.of(context)
                                                .scaffoldBackgroundColor,
                                            width: 2),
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
                consumerView: 'signWrangler',
              ),

              _buildRevenueDashboard(),
              const SizedBox(height: 20),

              // Open Job Board CTA
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('signJobs')
                    .where('status', isEqualTo: 'open')
                    .limit(5)
                    .snapshots(),
                builder: (context, snapshot) {
                  final hasJobs =
                      snapshot.hasData && snapshot.data!.docs.isNotEmpty;

                  return OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          ReallyColors.deepBlue.withValues(alpha: 0.05),
                      side: const BorderSide(
                          color: ReallyColors.deepBlue, width: 1.5),
                      minimumSize: const Size(double.infinity, 55),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      openNewScreen(context, const WranglerJobBoardScreen());
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.work_outline,
                                color: ReallyColors.deepBlue),
                            if (hasJobs)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          "Browse Open Jobs",
                          style: TextStyle(
                            color: ReallyColors.deepBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_ios,
                            color: ReallyColors.deepBlue, size: 14),
                      ],
                    ),
                  );
                },
              ),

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
                          color: isSelected
                              ? ReallyColors.deepBlue
                              : Theme.of(context).colorScheme.onSurface,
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
                      .collection('signJobs')
                      .where('wranglerId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return const Center(child: Text("Error loading jobs"));
                    }

                    // Filter locally to avoid requiring composite Firestore indexes
                    final allDocs = snapshot.data?.docs ?? [];
                    final List<QueryDocumentSnapshot> docs;

                    if (selectedIndex == 0) {
                      // Pending: jobs claimed from board OR directly booked by broker
                      docs = allDocs.where((d) {
                        final s = (d.data() as Map<String, dynamic>)['status'];
                        return s == 'claimed' || s == 'pending_acceptance';
                      }).toList();
                    } else if (selectedIndex == 1) {
                      // In Progress: active jobs including sign picked up
                      docs = allDocs.where((d) {
                        final s = (d.data() as Map<String, dynamic>)['status'];
                        return s == 'in_progress' || s == 'Sign Picked Up';
                      }).toList();
                    } else {
                      // Submitted / Awaiting Approval
                      // Once the Broker approves & releases funds ('Completed'),
                      // the job falls off this workflow and moves to Billings.
                      docs = allDocs.where((d) {
                        final s = (d.data() as Map<String, dynamic>)['status'];
                        return s == 'Pending Approval';
                      }).toList();
                    }

                    // Sort locally
                    docs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      if (selectedIndex == 2) {
                        // Submitted jobs: newest completion/submission first
                        final aTs = (aData['completedAt'] as Timestamp?) ??
                            (aData['submittedAt'] as Timestamp?) ??
                            Timestamp.now();
                        final bTs = (bData['completedAt'] as Timestamp?) ??
                            (bData['submittedAt'] as Timestamp?) ??
                            Timestamp.now();
                        return bTs.compareTo(aTs);
                      } else {
                        // Active jobs: sort by scheduled date closest to today
                        final aTs =
                            (aData['scheduledDateTime'] as Timestamp?) ??
                                Timestamp.fromMillisecondsSinceEpoch(0);
                        final bTs =
                            (bData['scheduledDateTime'] as Timestamp?) ??
                                Timestamp.fromMillisecondsSinceEpoch(0);
                        return aTs.compareTo(bTs); // Ascending order
                      }
                    });

                    if (docs.isEmpty) {
                      String emptyTitle = "No Claimed Jobs";
                      String emptySubtitle =
                          "Tap 'Browse Open Jobs' above to view and claim available sign requests.";
                      if (selectedIndex == 1) {
                        emptyTitle = "No Jobs In Progress";
                        emptySubtitle =
                            "Jobs you have accepted and are currently handling will appear here.";
                      } else if (selectedIndex == 2) {
                        emptyTitle = "No Jobs Awaiting Approval";
                        emptySubtitle =
                            "Jobs with submitted photos awaiting broker approval will appear here.\nOnce approved, completed jobs move to your Billings tab.";
                      }

                      return EmptyStateWidget(
                        icon: Icons.assignment_turned_in_outlined,
                        title: emptyTitle,
                        subtitle: emptySubtitle,
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length + (selectedIndex == 2 ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (selectedIndex == 2 && index == 0) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline,
                                    size: 18,
                                    color: ReallyColors.primaryOrange),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Work submitted. Once the broker releases funds, completed runs move permanently to your Billings tab.",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        final int docIndex =
                            selectedIndex == 2 ? index - 1 : index;
                        final data =
                            docs[docIndex].data() as Map<String, dynamic>;

                        final bool isInstall =
                            data['isInstall'] as bool? ?? true;
                        String addressStr = 'No Address';
                        if (isInstall) {
                          addressStr = (data['pickupAddress'] as String?) ??
                              (data['address'] as String?) ??
                              'No Address';
                        } else {
                          addressStr = (data['address'] as String?) ??
                              (data['pickupAddress'] as String?) ??
                              'No Address';
                        }
                        if (addressStr.isEmpty) addressStr = 'No Address';

                        String dateStr = "Not set";
                        if (data['scheduledDateTime'] != null) {
                          dateStr = DateFormat('MMM d, yyyy h:mm a').format(
                              (data['scheduledDateTime'] as Timestamp)
                                  .toDate());
                        }

                        return FreelancerItemCard(
                          type: data['jobType'] ?? "Sign Job",
                          address: addressStr,
                          date: dateStr,
                          price:
                              "\$${(data['wranglerPayout'] ?? 0).toStringAsFixed(2)}",
                          status: data['status'] ?? "Unknown",
                          onTap: () {
                            final bookingId = docs[docIndex].id;
                            if (selectedIndex == 0) {
                              openNewScreen(context,
                                  JobPendingScreen(bookingId: bookingId));
                            } else if (selectedIndex == 1 ||
                                selectedIndex == 2) {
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
        final insExpiry = data['insuranceExpiryDate'] as Timestamp?;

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
        if (insExpiry != null) {
          final diff = insExpiry.toDate().difference(now).inDays;
          if (diff < 0) {
            warnings.add("Auto Insurance is expired!");
          } else if (diff <= 14) {
            warnings.add("Auto Insurance expires in $diff days.");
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
          .collection('signJobs')
          .where('wranglerId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'Completed')
          .snapshots(),
      builder: (context, snapshot) {
        double totalRevenue = 0.0;
        int completedJobs = 0;

        if (snapshot.hasData) {
          completedJobs = snapshot.data!.docs.length;
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final price = data['wranglerPayout'];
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
