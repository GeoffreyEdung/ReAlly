import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/screens/sign_wrangler/others/home/upload_image.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class JobInProgressScreen extends StatefulWidget {
  final String bookingId;
  const JobInProgressScreen({super.key, required this.bookingId});

  @override
  State<JobInProgressScreen> createState() => _JobInProgressScreenState();
}

class _JobInProgressScreenState extends State<JobInProgressScreen> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          "Job details",
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          const SizedBox(width: 8),
        ],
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
                      Text(
                        data['serviceAddress'] ?? 'No Address',
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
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
                        '\$${(data['servicePrice'] ?? 0).toStringAsFixed(0)}',
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Project picked up?",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Switch(
                      value: provider.jobPickedUp,
                      activeThumbColor: ReallyColors.deepBlue,
                      onChanged: (value) {
                        context.read<AppProvider>().toggleJobPickedUp(value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                ActionButton(
                  title: "Continue",
                  onPressed: () {
                    openNewScreen(context, UploadImageScreen());
                  },
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
