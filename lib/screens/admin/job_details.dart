import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/pricing_calculator.dart';

class JobDetailsScreen extends StatefulWidget {
  final String bookingId;
  const JobDetailsScreen({super.key, required this.bookingId});

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _priceController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream:
          _firestore.collection('bookings').doc(widget.bookingId).snapshots(),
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
        final String title = data['serviceTitle'] ?? "Untitled Job";
        final String address = data['serviceAddress'] ?? "No Address";
        final String status = data['status'] ?? "Unknown";
        final double price = (data['servicePrice'] ?? 0).toDouble();
        final String agentName = data['agentName'] ?? "Unknown Agent";
        final String description =
            data['serviceDescription'] ?? "No notes available.";
        final String agentPhoto = data['agentPhotoURL'] ?? "";
        final String freelancerPhoto = data['freelancerPhotoURL'] ?? "";
        final List<String> verificationImages =
            List<String>.from(data['verificationImages'] ?? []);

        final List<String> months = [
          "Jan",
          "Feb",
          "Mar",
          "Apr",
          "May",
          "Jun",
          "Jul",
          "Aug",
          "Sep",
          "Oct",
          "Nov",
          "Dec"
        ];
        final DateTime dateTime =
            (data['serviceDateTime'] as Timestamp?)?.toDate() ?? DateTime.now();
        final String formattedDateTime =
            "${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}";

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: const Text(
              "Jobs details",
              style: TextStyle(fontSize: 18),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Job Info Card
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  decoration: BoxDecoration(
                    border: Border.all(color: ReallyColors.lightGray2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        address,
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDateTime,
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Status: $status",
                        style: const TextStyle(
                            color: ReallyColors.semiTransparent2),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Offer: \$${price.toStringAsFixed(0)}",
                            style: const TextStyle(
                                color: ReallyColors.primaryOrange,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                          if (status != 'Completed')
                            TextButton.icon(
                              onPressed: () => _showOverrideDialog(price),
                              icon: const Icon(Icons.edit, size: 16),
                              label: const Text("Override Fee",
                                  style: TextStyle(fontSize: 12)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Agent
                const Text("Agent",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                _buildUserCard(agentName, agentPhoto,
                    "Agent ID: ${data['agentId']?.toString().substring(0, 8) ?? 'N/A'}",
                    placeholder: Images.photographer1),

                const SizedBox(height: 30),

                // Photographer / Ally
                const Text("Ally / Signs",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                _buildUserCard(
                    data['freelancerType'] ?? "Not assigned",
                    freelancerPhoto,
                    "Freelancer ID: ${data['freelancerId']?.toString().substring(0, 8) ?? 'N/A'}",
                    height: 100,
                    placeholder: Images.photographer2),

                const SizedBox(height: 40),

                // Notes
                const Text("Notes",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(color: ReallyColors.semiTransparent2),
                ),

                const SizedBox(height: 50),

                // Images
                const Text("Images",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 80,
                  child: verificationImages.isEmpty
                      ? const Center(child: Text("No verification images"))
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: verificationImages.length,
                          itemBuilder: (context, index) =>
                              _buildImage(verificationImages[index]),
                        ),
                ),

                const SizedBox(height: 60),

                // Payout Button
                if (status != 'Completed')
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ReallyColors.deepBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () =>
                          _handlePayout(price, data['isMyAlly'] ?? false),
                      child: const Text(
                        "Finalize & Payout",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showOverrideDialog(double currentPrice) {
    _priceController.text = currentPrice.toStringAsFixed(0);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Override Fee"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Manually adjust the service cost for this job."),
            const SizedBox(height: 16),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: "\$",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                hintText: "Enter new amount",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final newPrice = double.tryParse(_priceController.text);
              if (newPrice == null) return;
              final nav = Navigator.of(ctx);
              EasyLoading.show(status: 'Updating fee...');
              try {
                await _firestore
                    .collection('bookings')
                    .doc(widget.bookingId)
                    .update({'servicePrice': newPrice});
                nav.pop();
                EasyLoading.showSuccess('Fee successfully overridden.');
              } catch (e) {
                EasyLoading.showError('Error updating fee.');
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _handlePayout(double price, bool isMyAlly) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Payout"),
        content: Text(
            "This will trigger a multi-party payout (incorporating fees and service deductions) for job \$${price.toStringAsFixed(2)}. This action cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final nav = Navigator.of(ctx);
              EasyLoading.show(status: 'Processing payout...');
              try {
                final bool isMyAlly = data['isMyAlly'] ?? false;
                final bool needsSignService = data['needsSignService'] ?? false;
                final double payoutAmount =
                    PricingCalculator.calculateAllyPayout(price, isMyAlly,
                        includeSignService: needsSignService);

                await _firestore
                    .collection('bookings')
                    .doc(widget.bookingId)
                    .update({
                  'status': 'Completed',
                  'paymentStatus': 'Paid',
                  'payoutAmount': payoutAmount,
                  'completedAt': FieldValue.serverTimestamp(),
                });
                nav.pop();
                EasyLoading.showSuccess(
                    'Payout sequence initiated via Stripe.');
              } catch (e) {
                EasyLoading.showError('Error processing payout.');
              }
            },
            child: const Text("Confirm & Send"),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(String name, String imagePath, String subtitle,
      {double height = 80, required String placeholder}) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: ReallyColors.lightGray2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: Colors.grey[200],
                backgroundImage: imagePath.startsWith('http')
                    ? NetworkImage(imagePath) as ImageProvider
                    : AssetImage(placeholder) as ImageProvider,
                onBackgroundImageError: (exception, stackTrace) =>
                    const Icon(Icons.person),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: ReallyColors.semiTransparent2),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String path) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey[200],
        image: DecorationImage(
          image: path.startsWith('http')
              ? NetworkImage(path) as ImageProvider
              : AssetImage(Images.house) as ImageProvider,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
