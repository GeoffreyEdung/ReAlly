import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/bookings_item_card.dart';
// <- this is BookingsItemCard
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class BookingsScreen extends StatefulWidget {
  BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();

  final List<Map<String, String>> photographers = [
    {
      "name": "John Kully",
      "status": "Active",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer1,
    },
    {
      "name": "James Smith",
      "status": "Inactive",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer2,
    },
    {
      "name": "Kassi Smith",
      "status": "Ongoing",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer3,
    },
    {
      "name": "James Smith",
      "status": "Photography",
      "fee": "\$200",
      "tags": "Standard photos, Drone, Twilight",
      "image": Images.photographer4,
    },
  ];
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(tabs.length, (index) {
                  final isSelected = index == selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => selectedIndex = index),
                    child: Container(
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
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }),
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
                      return const Center(
                        child: Text(
                          "No bookings found",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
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
                          imagePath: Images.photographer1,
                          onTap: () {
                            // Navigation logic can be refined
                          },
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
