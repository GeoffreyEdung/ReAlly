import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/sign_wrangler/others/settings/reject_reason.dart';
import 'package:really/screens/sign_wrangler/others/home/job_pending.dart';
import 'package:really/screens/sign_wrangler/others/home/job_in_progress.dart';
import 'package:really/screens/sign_wrangler/others/home/wrangler_job_board.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:intl/intl.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    _markAllAsRead();
  }

  Future<void> _markAllAsRead() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final unread = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    for (var doc in unread.docs) {
      doc.reference.update({'isRead': true});
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          "Notification",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: userId == null
            ? const Center(child: Text("Please login to see notifications"))
            : StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('notifications')
                    .where('userId', isEqualTo: userId)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_off_outlined,
                              size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            "No notifications yet",
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }

                  final notifications = snapshot.data!.docs;

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 30),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final data =
                          notifications[index].data() as Map<String, dynamic>;
                      final type = data['type'] ?? 'info';
                      final String? relatedId = data['relatedId'] as String?;

                      String? timestampStr;
                      if (data['createdAt'] != null) {
                        final dt = (data['createdAt'] as Timestamp).toDate();
                        timestampStr = DateFormat('MMM d, h:mm a').format(dt);
                      }

                      final docId = notifications[index].id;

                      return Dismissible(
                        key: Key(docId),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (direction) async {
                          return await showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text("Confirm"),
                                content: const Text("Are you sure you wish to delete this notification?"),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: const Text("CANCEL"),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    child: const Text("DELETE"),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        onDismissed: (direction) {
                          FirebaseFirestore.instance.collection('notifications').doc(docId).delete();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Notification deleted', style: TextStyle(color: Colors.white)), backgroundColor: Colors.black87, duration: Duration(seconds: 2)),
                          );
                        },
                        child: notificationCard(
                          context,
                          title: data['title'] ?? "Notification",
                          message: data['body'] ?? "",
                          timestamp: timestampStr,
                          onTap: () {
                            if (type == 'job_request' && relatedId != null && relatedId.isNotEmpty) {
                              openNewScreen(
                                  context,
                                  JobPendingScreen(
                                    bookingId: relatedId,
                                  ));
                            } else if (type == 'rejected' && relatedId != null && relatedId.isNotEmpty) {
                              openNewScreen(context,
                                  RejectReasonScreen(bookingId: relatedId));
                            } else if ((type == 'completed' || type == 'status_update') && relatedId != null && relatedId.isNotEmpty) {
                              openNewScreen(context,
                                  JobInProgressScreen(bookingId: relatedId));
                            } else if (type == 'new_sign_job') {
                              openNewScreen(context, const WranglerJobBoardScreen());
                            }
                          },
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget notificationCard(
    BuildContext context, {
    required String title,
    required String message,
    String? timestamp,
    VoidCallback? onTap,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (timestamp != null)
                      Text(
                        timestamp,
                        style: const TextStyle(
                          fontSize: 10,
                          color: ReallyColors.semiTransparent2,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ReallyColors.semiTransparent2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
