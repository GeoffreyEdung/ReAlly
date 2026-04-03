import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/utils/sanitizer.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns a stream of messages for a specific booking
  Stream<QuerySnapshot> getMessages(String bookingId) {
    return _firestore
        .collection('bookings')
        .doc(bookingId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Sends a text message
  Future<void> sendMessage(
      String bookingId, String senderId, String senderName, String text) async {
    String cleanText = text.trim();
    if (cleanText.isEmpty) return;
    if (cleanText.length > 2000) cleanText = cleanText.substring(0, 2000);

    await _firestore
        .collection('bookings')
        .doc(bookingId)
        .collection('messages')
        .add(Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'text': cleanText,
      'type': 'text',
      'timestamp': FieldValue.serverTimestamp(),
    }));

    await _updateBookingPreview(bookingId, cleanText, senderId);
  }

  /// Sends an image message
  Future<void> sendImage(
      String bookingId, String senderId, String senderName, String imageUrl) async {
    
    await _firestore
        .collection('bookings')
        .doc(bookingId)
        .collection('messages')
        .add(Sanitizer.sanitizeMap({
      'senderId': senderId,
      'senderName': senderName,
      'imageUrl': imageUrl,
      'type': 'image',
      'timestamp': FieldValue.serverTimestamp(),
    }));

    await _updateBookingPreview(bookingId, '📷 Image', senderId);
  }

  Future<void> _updateBookingPreview(String bookingId, String previewText, String senderId) async {
    await _firestore.collection('bookings').doc(bookingId).update(Sanitizer.sanitizeMap({
      'lastMessage': previewText,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'lastMessageSenderId': senderId,
      'isRead': false,
    }));
  }

  /// Marks a chat as read if the current user is not the sender of the last message
  Future<void> markAsRead(String bookingId, String currentUserId) async {
    final doc = await _firestore.collection('bookings').doc(bookingId).get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      final lastSenderId = data['lastMessageSenderId'];
      final isRead = data['isRead'] ?? true;
      
      if (!isRead && lastSenderId != currentUserId) {
        await _firestore.collection('bookings').doc(bookingId).update(Sanitizer.sanitizeMap({
          'isRead': true,
        }));
      }
    }
  }
}
