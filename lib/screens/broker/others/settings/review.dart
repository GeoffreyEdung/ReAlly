import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/screens/broker/others/settings/image_preview.dart';
import 'package:really/screens/broker/others/settings/reject_reason.dart';
import 'package:really/screens/broker/others/settings/second_payment_summary.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class ReviewScreen extends StatelessWidget {
  final String bookingId;
  const ReviewScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text("Booking not found")),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final String address = data['serviceAddress'] ?? 'No Address';
        final String description =
            data['serviceDescription'] ?? 'No notes provided';
        final double price = (data['servicePrice'] ?? 0).toDouble();
        final List<String> imageUrls =
            List<String>.from(data['verificationImages'] ?? []);

        final Timestamp? ts = data['serviceDateTime'];
        final String formattedDate = ts != null
            ? DateFormat("MMMM d, yyyy 'at' h:mm a").format(ts.toDate())
            : 'No date specified';

        return Scaffold(
          backgroundColor:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          appBar: AppBar(
            title: const Text(
              'Review',
              style: TextStyle(fontSize: 18),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          address,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          formattedDate,
                          style: const TextStyle(
                              color: ReallyColors.semiTransparent2),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'Notes',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                              color: ReallyColors.semiTransparent2),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'Offer',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '\$${price.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: ReallyColors.semiTransparent2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Images',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: imageUrls.isEmpty
                        ? const Center(child: Text("No images uploaded"))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: imageUrls.map((url) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 15),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: GestureDetector(
                                      onTap: () => openNewScreen(
                                        context,
                                        ImagePreviewScreen(imagePath: url),
                                      ),
                                      child: CachedNetworkImage(
                                        imageUrl: url,
                                        width: 100,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        placeholder: (context, url) => Container(
                                          width: 100,
                                          height: 80,
                                          color: Colors.grey[200],
                                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                        ),
                                        errorWidget: (context, url, error) => Container(
                                          width: 100,
                                          height: 80,
                                          color: Colors.grey[300],
                                          child: const Icon(Icons.error),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                  const SizedBox(height: 40),
                  ActionButton(
                    title: "Accept",
                    onPressed: () {
                      openNewScreen(
                          context,
                          SecondPaymentSummaryScreen(
                            bookingId: bookingId,
                          ));
                    },
                  ),
                  const SizedBox(height: 10),
                  ActionButton(
                    title: "Reject",
                    buttonColor: Colors.transparent,
                    buttonTextColor: ReallyColors.deepBlue,
                    onPressed: () {
                      openNewScreen(
                          context, RejectReasonScreen(bookingId: bookingId));
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
