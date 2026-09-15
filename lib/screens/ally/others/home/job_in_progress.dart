import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/job_map.dart';
import 'package:really/screens/ally/others/home/upload_image.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class JobInProgressScreen extends StatefulWidget {
  final String bookingId;
  const JobInProgressScreen({super.key, required this.bookingId});

  @override
  State<JobInProgressScreen> createState() => _JobInProgressScreenState();
}

class _JobInProgressScreenState extends State<JobInProgressScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Job details",
          style: TextStyle(fontSize: 18),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .doc(widget.bookingId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Job details not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(top: 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JobMap(
                        pickupAddress: data['pickupAddress'] ?? '',
                        dropoffAddress: data['serviceAddress'] ?? '',
                      ),
                      const SizedBox(height: 16),
                      Text(
                        data['brokerageName'] ?? 'Independent',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: ReallyColors.primaryOrange),
                      ),
                      Text(
                        "License: ${data['brokerLicense'] ?? 'N/A'}",
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                final addr = data['serviceAddress'] ?? '';
                                final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addr)}');
                                if (await canLaunchUrl(url)) {
                                  await launchUrl(url);
                                }
                              },
                              child: Text(
                                data['serviceAddress'] ?? 'No Address',
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold, color: ReallyColors.deepBlue, decoration: TextDecoration.underline),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.map_outlined, color: ReallyColors.primaryOrange, size: 28),
                            onPressed: () async {
                              final addr = data['serviceAddress'] ?? '';
                              final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addr)}');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url);
                              }
                            },
                            tooltip: 'View on Map',
                          )
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data['serviceTime'] ?? 'No Time Specified',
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
                        data['serviceDescription'] ?? 'No notes provided',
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
                        '\$${(data['servicePrice'] ?? 0).toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                if (data['status'] == 'In Progress' || data['status'] == 'Sign Picked Up')
                  ActionButton(
                      title: data['status'] == 'Sign Picked Up' 
                          ? (data['bookingMode'] == 'remove' ? "Complete Removal & Drop Off" : "Submit Install Photos")
                          : "Continue",
                      onPressed: () {
                        openNewScreen(context, UploadImageScreen(bookingId: widget.bookingId, step: data['status'] == 'Sign Picked Up' ? 2 : 1));
                      }),
                if (data['status'] == 'Pending Approval')
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Text(
                        "Work submitted. Awaiting broker approval.",
                        style: TextStyle(
                            color: ReallyColors.primaryOrange,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
