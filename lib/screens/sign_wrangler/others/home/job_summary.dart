import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/screens/sign_wrangler/others/home/image_preview.dart';
import 'package:really/screens/sign_wrangler/others/settings/reject_reason.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/components/primary/action_button.dart';

class JobSummaryScreen extends StatefulWidget {
  final String bookingId;
  const JobSummaryScreen({super.key, required this.bookingId});

  @override
  State<JobSummaryScreen> createState() => _JobSummaryScreenState();
}

class _JobSummaryScreenState extends State<JobSummaryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text(
          'Review',
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.message_outlined,
                color: ReallyColors.primaryOrange),
            onPressed: () {
              openNewScreen(
                  context,
                  ChatScreen(
                      jobId: widget.bookingId,
                      otherPartyName: "Agent (Owner)"));
            },
          ),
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

          return SafeArea(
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
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                          data['serviceInstructions'] ?? 'No notes provided',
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
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: GestureDetector(
                            onTap: () => openNewScreen(
                              context,
                              ImagePreviewScreen(imagePath: Images.house),
                            ),
                            child: Image.asset(
                              Images.house,
                              width: 100,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: GestureDetector(
                            onTap: () => openNewScreen(
                              context,
                              ImagePreviewScreen(imagePath: Images.house),
                            ),
                            child: Image.asset(
                              Images.house,
                              width: 100,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: GestureDetector(
                            onTap: () => openNewScreen(
                              context,
                              ImagePreviewScreen(imagePath: Images.house),
                            ),
                            child: Image.asset(
                              Images.house,
                              width: 100,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  ActionButton(
                    title: "Submit",
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('bookings')
                          .doc(widget.bookingId)
                          .update({'status': 'Completed'});

                      if (context.mounted) {
                        showSuccessDialog(
                            context: context,
                            successMessage:
                                "Your submissions are under review and will be approved by the agent",
                            onTap: () {
                              openSignWranglerBottomTabsScreen(context);
                            });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  ActionButton(
                    title: "Reject",
                    buttonColor: Colors.transparent,
                    buttonTextColor: ReallyColors.deepBlue,
                    onPressed: () {
                      openNewScreen(context, RejectReasonScreen());
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
