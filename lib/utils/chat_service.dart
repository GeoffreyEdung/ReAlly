import 'package:cloud_firestore/cloud_firestore.dart';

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

  /// Sends a message to a specific booking's chat room
  Future<void> sendMessage(
      String bookingId, String senderId, String senderName, String text) async {
    if (text.trim().isEmpty) return;

    await _firestore
        .collection('bookings')
        .doc(bookingId)
        .collection('messages')
        .add({
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Update the last message preview on the booking document
    await _firestore.collection('bookings').doc(bookingId).update({
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }
}
