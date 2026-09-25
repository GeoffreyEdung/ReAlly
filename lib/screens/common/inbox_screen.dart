import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:rxdart/rxdart.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please login to see messages")),
      );
    }

    final uid = user.uid;

    // Stream from regular ally bookings (Broker side)
    final bookingsBrokerStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('agentId', isEqualTo: uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();

    // Stream from regular ally bookings (Ally side)
    final bookingsAllyStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('freelancerId', isEqualTo: uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();

    // Stream from sign wrangler jobs (Broker side)
    final signJobsBrokerStream = FirebaseFirestore.instance
        .collection('signJobs')
        .where('brokerId', isEqualTo: uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();

    // Stream from sign wrangler jobs (Wrangler side)
    final signJobsWranglerStream = FirebaseFirestore.instance
        .collection('signJobs')
        .where('wranglerId', isEqualTo: uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor:
          Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(fontSize: 18)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<QuerySnapshot>>(
        stream: Rx.combineLatest4<QuerySnapshot, QuerySnapshot, QuerySnapshot, QuerySnapshot,
            List<QuerySnapshot>>(
          bookingsBrokerStream,
          bookingsAllyStream,
          signJobsBrokerStream,
          signJobsWranglerStream,
          (a, b, c, d) => [a, b, c, d],
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          // Merge both collections into a single list of (doc, collection) pairs
          final List<_ThreadEntry> threads = [];

          if (snapshot.hasData) {
            final bookingBrokerDocs = snapshot.data![0].docs;
            final bookingAllyDocs = snapshot.data![1].docs;
            final signJobBrokerDocs = snapshot.data![2].docs;
            final signJobWranglerDocs = snapshot.data![3].docs;

            void addDocs(List<QueryDocumentSnapshot> docs, String collection) {
              for (final doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                if (data['lastMessageTime'] != null) {
                  // Prevent duplicates if a user is somehow both parties (edge case)
                  if (!threads.any((t) => t.doc.id == doc.id)) {
                    // Filter out deleted/hidden chats for this user
                    final hiddenChats = data['hiddenChats'] as List<dynamic>? ?? [];
                    if (!hiddenChats.contains(uid)) {
                      threads.add(_ThreadEntry(
                        doc: doc,
                        collection: collection,
                        uid: uid,
                      ));
                    }
                  }
                }
              }
            }

            addDocs(bookingBrokerDocs, 'bookings');
            addDocs(bookingAllyDocs, 'bookings');
            addDocs(signJobBrokerDocs, 'signJobs');
            addDocs(signJobWranglerDocs, 'signJobs');

            // Sort all threads by most recent message
            threads.sort((a, b) {
              final tA = a.lastMessageTime;
              final tB = b.lastMessageTime;
              if (tA == null && tB == null) return 0;
              if (tA == null) return 1;
              if (tB == null) return -1;
              return tB.compareTo(tA);
            });
          }

          if (threads.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color:
                            ReallyColors.softBlueGrey2.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.forum_outlined,
                          size: 48,
                          color:
                              ReallyColors.deepBlue.withValues(alpha: 0.6)),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      "No Conversations Yet",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ReallyColors.deepBlue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Your messages with Allies, Brokers and Wranglers will appear here once a booking is made.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: threads.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, indent: 80),
            itemBuilder: (context, index) {
              final thread = threads[index];
              final data = thread.doc.data() as Map<String, dynamic>;
              final jobId = thread.doc.id;
              final collection = thread.collection;

              // Determine address label
              final address = data['serviceAddress'] ??
                  data['address'] ??
                  data['dropoffAddress'] ??
                  data['pickupAddress'] ??
                  "Unknown Address";

              // Determine the other party's name
              final String otherPartyName = thread.otherPartyName;

              // Determine receiver ID (for push notifications on reply)
              final String receiverId = thread.receiverId;

              final lastMessage =
                  data['lastMessage'] ?? "No messages yet";
              final lastTime = data['lastMessageTime'] as Timestamp?;
              final isRead = data['isRead'] ?? true;
              final lastSenderId =
                  data['lastMessageSenderId'] ?? "";
              final bool hasUnread =
                  !isRead && lastSenderId != uid;

              // Collection tag label
              final String tag = collection == 'signJobs'
                  ? 'Sign Job'
                  : 'Ally Booking';

              return Dismissible(
                key: Key(jobId),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text("Confirm"),
                        content: const Text("Are you sure you wish to delete this chat?"),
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
                onDismissed: (direction) async {
                  await FirebaseFirestore.instance.collection(collection).doc(jobId).update({
                    'hiddenChats': FieldValue.arrayUnion([uid])
                  });
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Chat removed'), duration: Duration(seconds: 2)),
                    );
                  }
                },
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  leading: Stack(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: collection == 'signJobs'
                            ? ReallyColors.primaryOrange.withValues(alpha: 0.15)
                            : ReallyColors.softBlueGrey2,
                        child: Text(
                          otherPartyName.isNotEmpty
                              ? otherPartyName[0].toUpperCase()
                              : "?",
                          style: TextStyle(
                            color: collection == 'signJobs'
                                ? ReallyColors.primaryOrange
                                : ReallyColors.deepBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      if (hasUnread)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          otherPartyName,
                          style: TextStyle(
                              fontWeight: hasUnread
                                  ? FontWeight.w900
                                  : FontWeight.bold,
                              fontSize: 15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (lastTime != null)
                        Text(
                          _formatDate(lastTime.toDate()),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: hasUnread
                                ? FontWeight.w900
                                : FontWeight.normal,
                            color: hasUnread
                                ? ReallyColors.deepBlue
                                : Colors.grey,
                          ),
                        ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: collection == 'signJobs'
                                ? ReallyColors.primaryOrange
                                    .withValues(alpha: 0.15)
                                : ReallyColors.softBlueGrey2,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: collection == 'signJobs'
                                  ? ReallyColors.primaryOrange
                                  : ReallyColors.deepBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: hasUnread
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: hasUnread
                                  ? ReallyColors.deepBlue
                                  : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  onTap: () {
                    openNewScreen(
                      context,
                      ChatScreen(
                        jobId: jobId,
                        collection: collection,
                        otherPartyName: otherPartyName,
                        receiverId: receiverId,
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day &&
        date.month == now.month &&
        date.year == now.year) {
      return DateFormat('h:mm a').format(date);
    }
    return DateFormat('MMM d').format(date);
  }
}

/// Represents one conversation thread from either collection.
class _ThreadEntry {
  final QueryDocumentSnapshot doc;
  final String collection;
  final String uid;

  _ThreadEntry({
    required this.doc,
    required this.collection,
    required this.uid,
  });

  DateTime? get lastMessageTime {
    final data = doc.data() as Map<String, dynamic>;
    final ts = data['lastMessageTime'] as Timestamp?;
    return ts?.toDate();
  }

  String get otherPartyName {
    final data = doc.data() as Map<String, dynamic>;
    if (collection == 'signJobs') {
      // Broker sees wranglerName; wrangler sees brokerName
      final myId = uid;
      final brokerId = data['brokerId'] ?? '';
      return myId == brokerId
          ? (data['wranglerName'] ?? 'Wrangler')
          : (data['brokerName'] ?? 'Broker');
    } else {
      final myId = uid;
      final agentId = data['agentId'] ?? '';
      return myId == agentId
          ? (data['freelancerName'] ?? 'Ally')
          : (data['agentName'] ?? 'Broker');
    }
  }

  String get receiverId {
    final data = doc.data() as Map<String, dynamic>;
    if (collection == 'signJobs') {
      final myId = uid;
      final brokerId = data['brokerId'] ?? '';
      return myId == brokerId
          ? (data['wranglerId'] ?? '')
          : brokerId;
    } else {
      final myId = uid;
      final agentId = data['agentId'] ?? '';
      return myId == agentId
          ? (data['freelancerId'] ?? '')
          : agentId;
    }
  }
}
