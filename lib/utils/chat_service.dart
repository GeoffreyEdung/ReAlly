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

    final Map<String, dynamic> payload = Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'text': cleanText,
      'type': 'text',
      'timestamp': Timestamp.now(),
    });

    // Include receiverId so the Cloud Function can deliver a push notification
    if (receiverId != null) payload['receiverId'] = receiverId;

    await _firestore
        .collection(collection)
        .doc(bookingId)
        .collection('messages')
        .add(payload);

    await _updatePreview(bookingId, cleanText, senderId, collection: collection);
  }

  /// Sends an image message.
  Future<void> sendImage(
      String bookingId, String senderId, String senderName, String imageUrl,
      {String collection = 'bookings', String? receiverId}) async {

    final Map<String, dynamic> payload = Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'imageUrl': imageUrl,
      'type': 'image',
      'timestamp': Timestamp.now(),
    });

    if (receiverId != null) payload['receiverId'] = receiverId;

    await _firestore
        .collection(collection)
        .doc(bookingId)
        .collection('messages')
        .add(payload);

    await _updatePreview(bookingId, '📷 Image', senderId, collection: collection);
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
}

