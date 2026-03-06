import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/bookings_item_card.dart';
// <- this is BookingsItemCard
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/admin/job_details.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Photographer", "Installer"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("Bookings", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tab Switcher
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: List.generate(tabs.length, (index) {
                    final isSelected = index == selectedIndex;
                    return GestureDetector(
                      onTap: () => setState(() => selectedIndex = index),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ReallyColors.softBlueGrey2
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          tabs[index],
                          style: TextStyle(
                            fontSize: 16,
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 30),

              // Content
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('freelancerType',
                          isEqualTo: tabs[selectedIndex] == 'Photographer'
                              ? 'Photographer'
                              : 'Sign Wrangler')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          "No bookings found",
                          style: TextStyle(
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.outline),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        return BookingsItemCard(
                          name: data['serviceTitle'] ?? "Untitled Job",
                          status: data['status'] ?? "Pending",
                          fee:
                              "\$${(data['servicePrice'] ?? 0).toStringAsFixed(0)}",
                          tags: data['serviceAddress'] ?? "No Address",
                          imagePath: data['photoURL'], // Dynamic photo URL
                          onTap: () => openNewScreen(
                            context,
                            JobDetailsScreen(bookingId: docs[index].id),
                          ),
                          statusColor: (data['status'] == 'Completed')
                              ? Colors.green
                              : (data['status'] == 'In Progress')
                                  ? Colors.blue
                                  : Colors.red,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
