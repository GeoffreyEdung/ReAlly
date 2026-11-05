import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/sanitizer.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns a stream of messages for a booking/job thread.
  /// [collection] defaults to 'bookings' for backward compatibility.
  Stream<QuerySnapshot> getMessages(String bookingId, {String collection = 'bookings'}) {
    return _firestore
        .collection(collection)
        .doc(bookingId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Sends a text message.
  Future<void> sendMessage(
      String bookingId, String senderId, String senderName, String text,
      {String collection = 'bookings', String? receiverId}) async {
    String cleanText = text.trim();
    if (cleanText.isEmpty) return;
    if (cleanText.length > 2000) cleanText = cleanText.substring(0, 2000);

    String? effectiveReceiverId = receiverId;
    if (effectiveReceiverId == null || effectiveReceiverId.isEmpty) {
      try {
        final parentDoc =
            await _firestore.collection(collection).doc(bookingId).get();
        if (parentDoc.exists) {
          final pData = parentDoc.data() ?? {};
          if (collection == 'signJobs') {
            final brokerId = pData['brokerId']?.toString();
            final wranglerId = pData['wranglerId']?.toString();
            effectiveReceiverId = (senderId == brokerId) ? wranglerId : brokerId;
          } else {
            final agentId = pData['agentId']?.toString();
            final freelancerId = pData['freelancerId']?.toString();
            effectiveReceiverId = (senderId == agentId) ? freelancerId : agentId;
          }
        }
      } catch (_) {}
    }

    final Map<String, dynamic> payload = Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'text': cleanText,
      'type': 'text',
      'timestamp': Timestamp.now(),
    });

    if (effectiveReceiverId != null && effectiveReceiverId.isNotEmpty) {
      payload['receiverId'] = effectiveReceiverId;
    }

    await _firestore
        .collection(collection)
        .doc(bookingId)
        .collection('messages')
        .add(payload);

    await _updatePreview(bookingId, cleanText, senderId, collection: collection);

    if (effectiveReceiverId != null &&
        effectiveReceiverId.isNotEmpty &&
        effectiveReceiverId != senderId) {
      try {
        await _firestore.collection('notifications').add(Sanitizer.sanitizeMap({
          'userId': effectiveReceiverId,
          'title': 'New message from $senderName',
          'body': cleanText,
          'type': 'chat_message',
          'bookingId': bookingId,
          'collection': collection,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'read': false,
        }));
      } catch (_) {}
    }
  }

  /// Sends an image message.
  Future<void> sendImage(
      String bookingId, String senderId, String senderName, String imageUrl,
      {String collection = 'bookings', String? receiverId}) async {
    String? effectiveReceiverId = receiverId;
    if (effectiveReceiverId == null || effectiveReceiverId.isEmpty) {
      try {
        final parentDoc =
            await _firestore.collection(collection).doc(bookingId).get();
        if (parentDoc.exists) {
          final pData = parentDoc.data() ?? {};
          if (collection == 'signJobs') {
            final brokerId = pData['brokerId']?.toString();
            final wranglerId = pData['wranglerId']?.toString();
            effectiveReceiverId = (senderId == brokerId) ? wranglerId : brokerId;
          } else {
            final agentId = pData['agentId']?.toString();
            final freelancerId = pData['freelancerId']?.toString();
            effectiveReceiverId = (senderId == agentId) ? freelancerId : agentId;
          }
        }
      } catch (_) {}
    }

    final Map<String, dynamic> payload = Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'imageUrl': imageUrl,
      'type': 'image',
      'timestamp': Timestamp.now(),
    });

    if (effectiveReceiverId != null && effectiveReceiverId.isNotEmpty) {
      payload['receiverId'] = effectiveReceiverId;
    }

    await _firestore
        .collection(collection)
        .doc(bookingId)
        .collection('messages')
        .add(payload);

    await _updatePreview(bookingId, 'Photo Attachment', senderId, collection: collection);

    if (effectiveReceiverId != null &&
        effectiveReceiverId.isNotEmpty &&
        effectiveReceiverId != senderId) {
      try {
        await _firestore.collection('notifications').add(Sanitizer.sanitizeMap({
          'userId': effectiveReceiverId,
          'title': 'New message from $senderName',
          'body': 'Sent a photo attachment',
          'type': 'chat_message',
          'bookingId': bookingId,
          'collection': collection,
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'read': false,
        }));
      } catch (_) {}
    }
  }

  Future<void> _updatePreview(String bookingId, String previewText, String senderId,
      {String collection = 'bookings'}) async {
    try {
      await _firestore.collection(collection).doc(bookingId).update(Sanitizer.sanitizeMap({
        'lastMessage': previewText,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastMessageSenderId': senderId,
        'isRead': false,
      }));
    } catch (_) {
      // Document may not have these fields (e.g. signJobs) — safe to ignore
    }
  }

  /// Marks a chat as read if the current user is not the sender of the last message.
  Future<void> markAsRead(String bookingId, String currentUserId,
      {String collection = 'bookings'}) async {
    final doc = await _firestore.collection(collection).doc(bookingId).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final lastSenderId = data['lastMessageSenderId'];
      final isRead = data['isRead'] ?? true;

      if (!isRead && lastSenderId != currentUserId) {
        await _firestore.collection(collection).doc(bookingId).update(Sanitizer.sanitizeMap({
          'isRead': true,
        }));
      }
    }
  }

  /// Reports objectionable content or an abusive user to ReAlly moderation (Apple Guideline 1.2).
  Future<void> reportContent({
    required String reporterId,
    required String reporterName,
    required String reportedUserId,
    required String reportedUserName,
    required String jobId,
    required String reason,
    String? details,
    String collection = 'bookings',
  }) async {
    final Map<String, dynamic> reportData = Sanitizer.sanitizeMap({
      'reporterId': reporterId,
      'reporterName': reporterName,
      'reportedUserId': reportedUserId,
      'reportedUserName': reportedUserName,
      'jobId': jobId,
      'collection': collection,
      'reason': reason,
      'details': details ?? '',
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('reports').add(reportData);
  }

  /// Blocks another user (Apple Guideline 1.2).
  Future<void> blockUser({
    required String currentUserId,
    required String blockedUserId,
  }) async {
    if (currentUserId.isEmpty || blockedUserId.isEmpty) return;
    await _firestore.collection('users').doc(currentUserId).update({
      'blockedUsers': FieldValue.arrayUnion([blockedUserId]),
    });
  }

  /// Unblocks a previously blocked user.
  Future<void> unblockUser({
    required String currentUserId,
    required String blockedUserId,
  }) async {
    if (currentUserId.isEmpty || blockedUserId.isEmpty) return;
    await _firestore.collection('users').doc(currentUserId).update({
      'blockedUsers': FieldValue.arrayRemove([blockedUserId]),
    });
  }

  /// Stream of user IDs blocked by [currentUserId].
  Stream<List<String>> getBlockedUsers(String currentUserId) {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return [];
      final data = snapshot.data();
      final list = data?['blockedUsers'] as List<dynamic>? ?? [];
      return list.map((e) => e.toString()).toList();
    });
  }
}

