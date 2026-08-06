import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:really/utils/functions.dart';
import 'package:rxdart/rxdart.dart';

class RevenueScreen extends StatelessWidget {
  const RevenueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('status', isEqualTo: 'Completed')
        .snapshots();

    final signJobsStream = FirebaseFirestore.instance
        .collection('signJobs')
        .where('status', isEqualTo: 'Completed')
        .snapshots();

    final combinedStream = Rx.combineLatest2(
      bookingsStream,
      signJobsStream,
      (QuerySnapshot bookings, QuerySnapshot signJobs) {
        return [...bookings.docs, ...signJobs.docs];
      },
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("Revenue", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StreamBuilder<List<DocumentSnapshot>>(
                stream: combinedStream,
                builder: (context, snapshot) {
                  double grossVolume = 0;
                  double platformNet = 0;
                  double freelancerPayouts = 0;

                  if (snapshot.hasData) {
                    for (var doc in snapshot.data!) {
                      final data = doc.data() as Map<String, dynamic>;
                      final isSignJob = doc.reference.parent.id == 'signJobs';

                      if (isSignJob) {
                        final price = toDouble(data['charge']);
                        final payout = toDouble(data['wranglerPayout']);
                        grossVolume += price;
                        freelancerPayouts += payout;
                        platformNet += (price - payout);
                      } else {
                        final price = toDouble(data['servicePrice']);
                        final payout = toDouble(data['payoutAmount']);
                        final isMyAlly = data['isMyAlly'] ?? false;
                        grossVolume += price;
                        final fee = PricingCalculator.calculatePlatformFee(price, isMyAlly);
                        platformNet += fee;
                        freelancerPayouts += (payout > 0) ? payout : (price - fee);
                      }
                    }
                  }

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).shadowColor.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildRevenueRow(
                          context,
                          label: "Gross Volume",
                          sublabel: "Total charged to Brokers",
                          value: grossVolume,
                          color: Theme.of(context).colorScheme.onSurface,
                          isBold: false,
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 12),
                        _buildRevenueRow(
                          context,
                          label: "Freelancer Payouts",
                          sublabel: "Paid out to Allies & Wranglers",
                          value: freelancerPayouts,
                          color: Colors.orange,
                          isBold: false,
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 12),
                        _buildRevenueRow(
                          context,
                          label: "Net Revenue",
                          sublabel: "What ReAlly keeps",
                          value: platformNet,
                          color: Theme.of(context).colorScheme.primary,
                          isBold: true,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),
              const Text(
                "Transaction History",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 15),
              Expanded(
                child: StreamBuilder<List<DocumentSnapshot>>(
                  stream: combinedStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data ?? [];
                    
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          "No revenue history yet.",
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      );
                    }

                    // Sort combined documents by createdAt descending
                    docs.sort((a, b) {
                      final aData = a.data() as Map<String, dynamic>;
                      final bData = b.data() as Map<String, dynamic>;
                      final aTime = aData['createdAt'] as Timestamp?;
                      final bTime = bData['createdAt'] as Timestamp?;
                      if (aTime == null || bTime == null) return 0;
                      return bTime.compareTo(aTime);
                    });

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final isSignJob = doc.reference.parent.id == 'signJobs';
                        
                        final date = (data['createdAt'] as Timestamp?)
                                ?.toDate()
                                .toString()
                                .split(' ')[0] ??
                            "Unknown";
                            
                        double gross = 0;
                        double payout = 0;
                        double net = 0;
                        String title = '';
                        
                        if (isSignJob) {
                          gross = toDouble(data['charge']);
                          payout = toDouble(data['wranglerPayout']);
                          net = gross - payout;
                          title = data['jobType'] ?? 'Sign Service';
                        } else {
                          gross = toDouble(data['servicePrice']);
                          payout = toDouble(data['payoutAmount']);
                          final isMyAlly = data['isMyAlly'] ?? false;
                          net = PricingCalculator.calculatePlatformFee(gross, isMyAlly);
                          title = data['serviceTitle'] ?? 'Service';
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    date,
                                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _buildMiniChip("Gross: \$${gross.toStringAsFixed(2)}", Colors.blue),
                                  _buildMiniChip("Payout: \$${payout.toStringAsFixed(2)}", Colors.orange),
                                  _buildMiniChip("Net: \$${net.toStringAsFixed(2)}", Colors.green),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRevenueRow(
    BuildContext context, {
    required String label,
    required String sublabel,
    required double value,
    required Color color,
    required bool isBold,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                fontSize: isBold ? 16 : 14,
                color: color,
              ),
            ),
            Text(
              sublabel,
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ),
        Text(
          "\$${value.toStringAsFixed(2)}",
          style: TextStyle(
            fontSize: isBold ? 20 : 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

