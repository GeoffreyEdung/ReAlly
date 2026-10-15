import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/utils/app_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/utils/chat_service.dart';
import 'package:really/utils/really_colors.dart';

class ChatScreen extends StatefulWidget {
  final String jobId;
  final String otherPartyName;
  /// Firestore collection where messages are stored. Defaults to 'bookings'.
  final String collection;
  /// The UID of the other party — used to deliver push notifications and block/report.
  final String? receiverId;

  const ChatScreen({
    required this.jobId,
    required this.otherPartyName,
    this.collection = 'bookings',
    this.receiverId,
    super.key,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  final ScrollController _scrollController = ScrollController();
  String? _effectiveReceiverId;

  @override
  void initState() {
    super.initState();
    _effectiveReceiverId = widget.receiverId;
    if (_effectiveReceiverId == null || _effectiveReceiverId!.isEmpty) {
      _resolveReceiverId();
    }
  }

  Future<void> _resolveReceiverId() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(widget.collection)
          .doc(widget.jobId)
          .get();
      if (doc.exists && mounted) {
        final data = doc.data() ?? {};
        final myId = FirebaseAuth.instance.currentUser?.uid;
        if (widget.collection == 'signJobs') {
          final brokerId = data['brokerId'];
          final wranglerId = data['wranglerId'];
          setState(() {
            _effectiveReceiverId = (myId == brokerId) ? wranglerId : brokerId;
          });
        } else {
          final agentId = data['agentId'];
          final freelancerId = data['freelancerId'];
          setState(() {
            _effectiveReceiverId = (myId == agentId) ? freelancerId : agentId;
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showReportDialog(
      BuildContext context, String currentUserId, String currentUserName) {
    String selectedReason = 'Harassment or offensive behavior';
    final TextEditingController detailsCtrl = TextEditingController();

    final List<String> reasons = [
      'Harassment or offensive behavior',
      'Inappropriate messages or content',
      'Spam or advertising',
      'Off-platform payment solicitation',
      'Other safety concern',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.flag_outlined, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Report ${widget.otherPartyName}",
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  "ReAlly has zero tolerance for objectionable content, harassment, or unsafe behavior. Reports are reviewed by our safety team within 24 hours.",
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Reason for report:",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                ...reasons.map((r) {
                  final isSelected = selectedReason == r;
                  return InkWell(
                    onTap: () {
                      setModalState(() => selectedReason = r);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: isSelected
                                ? ReallyColors.primaryOrange
                                : Colors.grey,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              r,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                TextField(
                  controller: detailsCtrl,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    hintText: "Additional details (optional)...",
                    hintStyle: const TextStyle(fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          EasyLoading.show(status: 'Submitting report...');
                          try {
                            await _chatService.reportContent(
                              reporterId: currentUserId,
                              reporterName: currentUserName,
                              reportedUserId:
                                  _effectiveReceiverId ?? 'unknown',
                              reportedUserName: widget.otherPartyName,
                              jobId: widget.jobId,
                              reason: selectedReason,
                              details: detailsCtrl.text.trim(),
                              collection: widget.collection,
                            );
                            EasyLoading.dismiss();
                            if (context.mounted) {
                              showDialog(
                                context: context,
                                builder: (alertCtx) => AlertDialog(
                                  title: const Row(
                                    children: [
                                      Icon(Icons.check_circle,
                                          color: Colors.green),
                                      SizedBox(width: 8),
                                      Text("Report Submitted"),
                                    ],
                                  ),
                                  content: const Text(
                                    "Thank you for reporting. Our moderation team investigates all reports within 24 hours. You can also block this user to prevent further contact.",
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(alertCtx),
                                      child: const Text("OK"),
                                    ),
                                  ],
                                ),
                              );
                            }
                          } catch (e) {
                            EasyLoading.dismiss();
                            EasyLoading.showError("Failed to submit report: $e");
                          }
                        },
                        child: const Text("Submit Report"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggleBlockUser(BuildContext context, String currentUserId,
      {required bool isBlocked}) {
    final targetId = _effectiveReceiverId;
    if (targetId == null || targetId.isEmpty) {
      EasyLoading.showInfo("User identifier not available to block.");
      return;
    }

    if (isBlocked) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text("Unblock ${widget.otherPartyName}?"),
          content: const Text("This user will be able to message you again."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ReallyColors.primaryOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _chatService.unblockUser(
                    currentUserId: currentUserId,
                    blockedUserId: targetId,
                  );
                  EasyLoading.showSuccess("${widget.otherPartyName} unblocked.");
                } catch (e) {
                  EasyLoading.showError("Failed to unblock: $e");
                }
              },
              child: const Text("Unblock"),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text("Block ${widget.otherPartyName}?"),
          content: const Text(
            "Are you sure you want to block this user? They will not be able to message you or reach you regarding this booking.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[700],
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _chatService.blockUser(
                    currentUserId: currentUserId,
                    blockedUserId: targetId,
                  );
                  EasyLoading.showSuccess("${widget.otherPartyName} blocked.");
                } catch (e) {
                  EasyLoading.showError("Failed to block: $e");
                }
              },
              child: const Text("Block User"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";
    final appProvider = context.read<AppProvider>();

    return StreamBuilder<List<String>>(
      stream: _chatService.getBlockedUsers(currentUserId),
      builder: (context, blockedSnapshot) {
        final blockedUsers = blockedSnapshot.data ?? [];
        final isBlocked = _effectiveReceiverId != null &&
            blockedUsers.contains(_effectiveReceiverId);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.otherPartyName,
                    style: const TextStyle(fontSize: 16)),
                Text(
                  isBlocked ? "Blocked" : "ReAlly Secure Chat",
                  style: TextStyle(
                    fontSize: 11,
                    color: isBlocked ? Colors.red : Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                tooltip: "Options",
                onSelected: (value) {
                  if (value == 'report') {
                    _showReportDialog(
                        context, currentUserId, appProvider.userName);
                  } else if (value == 'block') {
                    _toggleBlockUser(context, currentUserId,
                        isBlocked: isBlocked);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined,
                            color: Colors.red[700], size: 20),
                        const SizedBox(width: 12),
                        const Text("Report User",
                            style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(
                          isBlocked ? Icons.lock_open : Icons.block,
                          color: isBlocked
                              ? Colors.green
                              : Colors.orange[800],
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(isBlocked ? "Unblock User" : "Block User"),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Builder(
              builder: (context) {
                if (currentUserId.isNotEmpty) {
                  _chatService.markAsRead(widget.jobId, currentUserId,
                      collection: widget.collection);
                }
                return Column(
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: _chatService.getMessages(widget.jobId,
                            collection: widget.collection),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }

                          final messages = snapshot.data?.docs ?? [];

                          if (messages.isEmpty) {
                            return const Center(
                              child: Text(
                                "No messages yet. Start the conversation!",
                                style: TextStyle(color: Colors.grey),
                              ),
                            );
                          }

                          return ListView.builder(
                            reverse: true,
                            controller: _scrollController,
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final data = messages[index].data()
                                  as Map<String, dynamic>;
                              final isMe = data['senderId'] == currentUserId;

                              return Align(
                                alignment: isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 4),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? ReallyColors.primaryOrange
                                        : Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (data['type'] == 'image' &&
                                          data['imageUrl'] != null)
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4.0),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: CachedNetworkImage(
                                              imageUrl: data['imageUrl'],
                                              fit: BoxFit.cover,
                                              placeholder: (context, url) =>
                                                  Container(
                                                height: 200,
                                                width: 200,
                                                color: Colors.grey[200],
                                                child: const Center(
                                                  child:
                                                      CircularProgressIndicator(),
                                                ),
                                              ),
                                              errorWidget:
                                                  (context, url, error) =>
                                                      Container(
                                                height: 200,
                                                width: 200,
                                                color: Colors.grey[300],
                                                child: const Icon(Icons.error,
                                                    color: Colors.grey),
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (data['text'] != null &&
                                          data['text'].toString().isNotEmpty)
                                        Text(
                                          data['text'],
                                          style: TextStyle(
                                            color: isMe
                                                ? Colors.white
                                                : Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    if (isBlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        color: Colors.red.withValues(alpha: 0.08),
                        child: Row(
                          children: [
                            const Icon(Icons.block,
                                color: Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "You have blocked ${widget.otherPartyName}. Unblock to send messages.",
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 13),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _toggleBlockUser(
                                  context, currentUserId,
                                  isBlocked: true),
                              child: const Text("Unblock",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                decoration: InputDecoration(
                                  hintText: "Type a message...",
                                  hintStyle: const TextStyle(fontSize: 14),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(30),
                                    borderSide: BorderSide.none,
                                  ),
                                  filled: true,
                                  fillColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              backgroundColor: ReallyColors.primaryOrange,
                              child: IconButton(
                                icon: const Icon(Icons.send,
                                    color: Colors.white, size: 20),
                                onPressed: () async {
                                  final text = _messageController.text.trim();
                                  if (text.isEmpty) return;

                                  _messageController.clear();
                                  try {
                                    await _chatService.sendMessage(
                                      widget.jobId,
                                      currentUserId,
                                      appProvider.userName,
                                      text,
                                      collection: widget.collection,
                                      receiverId: _effectiveReceiverId,
                                    );
                                  } catch (e) {
                                    _messageController.text =
                                        text; // restore text
                                    EasyLoading.showError(
                                        'Failed to send message: $e');
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
