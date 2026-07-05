import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/utils/app_provider.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/utils/chat_service.dart';
import 'package:really/utils/really_colors.dart';

class ChatScreen extends StatefulWidget {
  final String jobId;
  final String otherPartyName;
  /// Firestore collection where messages are stored. Defaults to 'bookings'.
  final String collection;
  /// The UID of the other party — used to deliver push notifications.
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

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final appProvider = context.read<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title:
            Text(widget.otherPartyName, style: const TextStyle(fontSize: 16)),
      ),
      body: Builder(
        builder: (context) {
          if (currentUserId != null) {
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
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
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
                    final data = messages[index].data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == currentUserId;

                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (data['type'] == 'image' && data['imageUrl'] != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    data['imageUrl'],
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        height: 200,
                                        width: 200,
                                        color: Colors.grey[200],
                                        child: const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 200,
                                      width: 200,
                                      color: Colors.grey[300],
                                      child: const Icon(Icons.error, color: Colors.grey),
                                    ),
                                  ),
                                ),
                              ),
                            if (data['text'] != null && data['text'].toString().isNotEmpty)
                              Text(
                                data['text'],
                                style: TextStyle(
                                  color: isMe
                                      ? Colors.white
                                      : Theme.of(context).colorScheme.onSurface,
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
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.photo_camera, color: Colors.grey),
                  onPressed: () async {
                    if (currentUserId == null) return;
                    final ImagePicker picker = ImagePicker();
                    final XFile? picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                    if (picked != null) {
                      EasyLoading.show(status: 'Sending...');
                      try {
                        final File file = File(picked.path);
                        final ref = FirebaseStorage.instance.ref().child('chats/${widget.jobId}/${DateTime.now().millisecondsSinceEpoch}.jpg');
                        await ref.putFile(file);
                        final url = await ref.getDownloadURL();
                        await _chatService.sendImage(
                          widget.jobId, currentUserId, appProvider.userName, url,
                          collection: widget.collection,
                          receiverId: widget.receiverId,
                        );
                        EasyLoading.dismiss();
                      } catch (e) {
                        EasyLoading.showError('Failed to send image');
                      }
                    }
                  },
                ),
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
                      fillColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: ReallyColors.primaryOrange,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: () async {
                      final text = _messageController.text.trim();
                      if (text.isEmpty) return;

                      _messageController.clear();
                      try {
                        await _chatService.sendMessage(
                          widget.jobId,
                          currentUserId ?? "unknown",
                          appProvider.userName,
                          text,
                          collection: widget.collection,
                          receiverId: widget.receiverId,
                        );
                      } catch (e) {
                        _messageController.text = text; // restore text
                        EasyLoading.showError('Failed to send message: $e');
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }),
  );
}
}
