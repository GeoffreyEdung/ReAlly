import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/components/secondary/for-broker/select_ally_job.dart';
import 'package:really/components/secondary/for-broker/select_sign_job.dart';
import 'package:really/screens/broker/others/home/notification.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/secondary/ad_carousel_banner.dart';
import 'package:really/screens/common/inbox_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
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
                      StreamBuilder<List<QuerySnapshot>>(
                        stream: Rx.combineLatest2<QuerySnapshot, QuerySnapshot, List<QuerySnapshot>>(
                          FirebaseFirestore.instance
                              .collection('bookings')
                              .where('agentId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                              .where('isRead', isEqualTo: false)
                              .snapshots(),
                          FirebaseFirestore.instance
                              .collection('signJobs')
                              .where('brokerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                              .where('isRead', isEqualTo: false)
                              .snapshots(),
                          (a, b) => [a, b],
                        ),
                        builder: (context, snap) {
                          final uid = FirebaseAuth.instance.currentUser?.uid;
                          int unread = 0;
                          if (snap.hasData) {
                            for (final qs in snap.data!) {
                              unread += qs.docs.where((d) {
                                final data = d.data() as Map<String, dynamic>;
                                return data['lastMessageSenderId'] != uid;
                              }).length;
                            }
                          }
                          return InkWell(
                            onTap: () {
                              openNewScreen(context, const InboxScreen());
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  radius: 20,
                                  child: const Icon(Icons.chat_bubble_outline,
                                      color: ReallyColors.semiTransparent2, size: 20),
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
                                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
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
                      const SizedBox(width: 10),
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
              const SizedBox(height: 50),
              StreamBuilder<List<QueryDocumentSnapshot>>(
                stream: Rx.combineLatest2(
                  FirebaseFirestore.instance
                      .collection('bookings')
                      .where('agentId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  FirebaseFirestore.instance
                      .collection('signJobs')
                      .where('brokerId',
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  (QuerySnapshot b, QuerySnapshot s) => [...b.docs, ...s.docs],
                ),
                builder: (context, snapshot) {
                  int ongoingCount = 0;
                  double totalSpending = 0;

                  if (snapshot.hasData) {
                    for (var doc in snapshot.data!) {
                      final data = doc.data() as Map<String, dynamic>;
                      final status = (data['status'] ?? '').toString().toLowerCase();
                      if (status == 'awaiting approval' ||
                          status == 'in progress' ||
                          status == 'in_progress' ||
                          status == 'open' ||
                          status == 'claimed' ||
                          status == 'pending_acceptance') {
                        ongoingCount++;
                      }
                      if (data['paymentStatus'] == 'Paid' || (data.containsKey('charge') && status != 'cancelled')) {
                        final val = data['servicePrice'] ?? data['charge'] ?? 0;
                        totalSpending += (val as num).toDouble();
                      }
                    }
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatBox("Ongoing jobs", ongoingCount.toString()),
                      const SizedBox(width: 10),
                      _buildStatBox("Total Spending",
                          "\$${totalSpending.toStringAsFixed(2)}"),
                    ],
                  );
                },
              ),
              const SizedBox(height: 60),
              FunctionButton(
                icon: Images.plus,
                label: "Add and remove sign only",
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => SelectSignJobDialog(),
                  );
                },
              ),
              FunctionButton(
                icon: Images.plus,
                label: "Start here and book an Ally",
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => SelectAllyJobDialog(),
                  );
                },
              ),
              AdCarouselBanner(
                zipCode: context.read<AppProvider>().userZipCode ?? '',
                consumerView: 'broker',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value) {
    return Expanded(
      child: Container(
        height: 110,
        width: MediaQuery.of(context).size.width / 3,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
