import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(fontSize: 18)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where(
              Filter.or(
                Filter('agentId', isEqualTo: user?.uid),
                Filter('freelancerId', isEqualTo: user?.uid),
              ),
            )
            .orderBy('lastMessageTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: ReallyColors.softBlueGrey2.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.forum_outlined,
                          size: 48,
                          color: ReallyColors.deepBlue.withValues(alpha: 0.6)),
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
                      "Your messages with Allies and Brokers will appear here once a booking is initiated.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: docs.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, indent: 80),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final bookingId = docs[index].id;
              final address = data['serviceAddress'] ?? "Unknown Address";
              final lastMessage = data['lastMessage'] ?? "No messages yet";
              final lastTime = data['lastMessageTime'] as Timestamp?;
              final freelancerName = data['freelancerName'] ?? "Ally";
              final agentName = data['agentName'] ?? "Broker";

              // Decide which name to show as the "Other Party"
              final otherPartyName =
                  (user?.uid == data['agentId']) ? freelancerName : agentName;

              final isRead = data['isRead'] ?? true;
              final lastSenderId = data['lastMessageSenderId'] ?? "";
              final bool hasUnread = !isRead && lastSenderId != user?.uid;

              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                leading: Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: ReallyColors.softBlueGrey2,
                      child: Text(
                        otherPartyName.isNotEmpty
                            ? otherPartyName[0].toUpperCase()
                            : "?",
                        style: TextStyle(
                          color: ReallyColors.deepBlue,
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
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                title: Text(
                  address,
                  style: TextStyle(
                      fontWeight: hasUnread ? FontWeight.w900 : FontWeight.bold,
                      fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    "$otherPartyName: $lastMessage",
                    style: TextStyle(
                      fontSize: 13,
                      color: hasUnread
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (lastTime != null)
                      Text(
                        _formatDate(lastTime.toDate()),
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    const SizedBox(height: 4),
                    const Icon(Icons.arrow_forward_ios,
                        size: 12, color: Colors.grey),
                  ],
                ),
                onTap: () {
                  openNewScreen(
                    context,
                    ChatScreen(
                      jobId: bookingId,
                      otherPartyName: otherPartyName,
                    ),
                  );
                },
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
