import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/functions.dart';

class JobReviewScreen extends StatefulWidget {
  final String bookingId;
  final String collection; // 'bookings' or 'signJobs'

  const JobReviewScreen({
    super.key,
    required this.bookingId,
    required this.collection,
  });

  @override
  State<JobReviewScreen> createState() => _JobReviewScreenState();
}

class _JobReviewScreenState extends State<JobReviewScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? data;
  List<String> proofs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchJobData();
  }

  Future<void> _fetchJobData() async {
    try {
      final doc = await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .get();
      if (doc.exists) {
        setState(() {
          data = doc.data() as Map<String, dynamic>;
          proofs = List<String>.from(data?['jobProofs'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      EasyLoading.showError("Failed to load job: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _approveJob() async {
    EasyLoading.show(status: 'Approving...');
    try {
      await firestore
          .collection(widget.collection)
          .doc(widget.bookingId)
          .update({'status': 'Completed'});

      // Notify the Wrangler/Freelancer
      final String? freelancerId = data?['freelancerId'];
      final String? wranglerId = data?['wranglerId'];
      final String? receiverId =
          (freelancerId != null && freelancerId.isNotEmpty)
              ? freelancerId
              : wranglerId;

      if (receiverId != null && receiverId.isNotEmpty) {
        await sendNotification(
          userId: receiverId,
          title: "Job Approved & Completed",
          message:
              "The Broker has approved your photo submissions. Great job!",
          type: "job_completed",
          bookingId: widget.bookingId,
        );
      }

      EasyLoading.dismiss();
      if (mounted) {
        EasyLoading.showSuccess("Job Approved!");
        Navigator.pop(context);
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Approval failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: ReallyColors.slateDark,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (data == null) {
      return Scaffold(
        backgroundColor: ReallyColors.slateDark,
        appBar: AppBar(
          backgroundColor: ReallyColors.slateDark,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Text(
            "Job data not found.",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: ReallyColors.slateDark,
      appBar: AppBar(
        backgroundColor: ReallyColors.slateDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Review Job Photos",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Uploaded Proofs",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (proofs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  "No photos uploaded yet.",
                  style: TextStyle(color: ReallyColors.semiTransparent2),
                ),
              ),
            if (proofs.isNotEmpty)
              Expanded(
                child: GridView.builder(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: proofs.length,
                  itemBuilder: (context, index) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        proofs[index],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                          color: Colors.grey,
                          child: const Icon(Icons.error),
                        ),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            color: Colors.grey[800],
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),
            ActionButton(
              title: "Approve Job & Release Funds",
              onPressed: _approveJob,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
