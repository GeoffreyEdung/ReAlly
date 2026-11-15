import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/utils/functions.dart';
import 'package:rxdart/rxdart.dart';

class BillingsScreen extends StatelessWidget {
  const BillingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

    final Stream<QuerySnapshot> bookingsStream = FirebaseFirestore.instance
        .collection('bookings')
        .where('agentId', isEqualTo: currentUserId)
        .where('paymentStatus', isEqualTo: 'Paid')
        .snapshots();

    final Stream<QuerySnapshot> signJobsStream = FirebaseFirestore.instance
        .collection('signJobs')
        .where('brokerId', isEqualTo: currentUserId)
        .snapshots();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Rx.combineLatest2(
        bookingsStream,
        signJobsStream,
        (QuerySnapshot bookings, QuerySnapshot signJobs) {
          final List<Map<String, dynamic>> transactions = [];

          // 1. Regular Bookings
          for (var doc in bookings.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = toDouble(data['servicePrice']);
            final DateTime date =
                (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
            final String title =
                data['jobType'] ?? data['freelancerType'] ?? 'Booking';

            transactions.add({
              'id': doc.id,
              'title': title,
              'amount': amount,
              'date': date,
              'isSignJob': false,
            });
          }

          // 2. Paid Sign Jobs
          for (var doc in signJobs.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final double charge = toDouble(data['charge']);
            final status = (data['status'] ?? '').toString().toLowerCase();

            // Include all charged sign jobs that are not cancelled
            if (charge > 0 && status != 'cancelled') {
              final DateTime date =
                  (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
              final String title = data['jobType'] ??
                  (data['isInstall'] == true
                      ? 'Sign Installation'
                      : 'Sign Removal');

              transactions.add({
                'id': doc.id,
                'title': title,
                'amount': charge,
                'date': date,
                'isSignJob': true,
              });
            }
          }

          // Sort newest to oldest
          transactions.sort((a, b) =>
              (b['date'] as DateTime).compareTo(a['date'] as DateTime));

          return transactions;
        },
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final transactions = snapshot.data ?? [];
        double totalSpending = 0;
        for (var tx in transactions) {
          totalSpending += (tx['amount'] as num).toDouble();
        }

        return Scaffold(
          backgroundColor:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Transaction History",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.05),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context)
                              .shadowColor
                              .withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Summary",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Total spending",
                              style: TextStyle(
                                fontSize: 14,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          "\$${totalSpending.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    "Payment History",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: transactions.isEmpty
                        ? const Center(
                            child: Text(
                              "No transactions found",
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            itemCount: transactions.length,
                            itemBuilder: (context, index) {
                              final tx = transactions[index];
                              final DateTime date = tx['date'] as DateTime;
                              final String formattedDate =
                                  "${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}";
                              final double amount = (tx['amount'] as num).toDouble();
                              final String title = tx['title'] as String;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.05),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Theme.of(context)
                                          .shadowColor
                                          .withValues(alpha: 0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          formattedDate,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      "\$${amount.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
