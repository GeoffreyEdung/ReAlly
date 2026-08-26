import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:really/screens/ad_rep/upload_ad.dart';
import 'package:really/utils/really_colors.dart';
import 'package:intl/intl.dart';

class AdRepDashboardScreen extends StatefulWidget {
  const AdRepDashboardScreen({super.key});

  @override
  State<AdRepDashboardScreen> createState() => _AdRepDashboardScreenState();
}

class _AdRepDashboardScreenState extends State<AdRepDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? currentUser = FirebaseAuth.instance.currentUser;

  Widget _buildAdList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) {
      return const Center(child: Text("No ads found in this category.", style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index].data() as Map<String, dynamic>;
        final bool isActive = data['active'] ?? false;
        final String imageUrl = data['imageUrl'] ?? '';
        final double price = (data['monthlyPrice'] ?? 0.0).toDouble();
        final String sponsorName = data['sponsorName'] ?? 'Unknown Sponsor';
        final String sponsorEmail = data['sponsorEmail'] ?? 'No Email';
        final String zipCode = data['zipCode'] ?? 'N/A';
        final String status = data['status'] ?? 'unknown';

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl.isNotEmpty)
                Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    image: DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            data['title'] ?? "Untitled Ad",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: isActive ? Colors.green : Colors.orange,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(sponsorName, style: const TextStyle(fontWeight: FontWeight.w600, color: ReallyColors.primaryOrange)),
                    Text(sponsorEmail, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Target Zip", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Text(zipCode, style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text("Monthly Revenue", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            Text(NumberFormat.currency(symbol: '\$').format(price), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                          ],
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Ad Sales Dashboard"),
          automaticallyImplyLeading: false,
          bottom: const TabBar(
            tabs: [
              Tab(text: "Active Sponsors"),
              Tab(text: "Past / Cancelled"),
            ],
            indicatorColor: ReallyColors.primaryOrange,
            labelColor: ReallyColors.primaryOrange,
          ),
        ),
        body: currentUser == null
            ? const Center(child: Text("Not logged in."))
            : StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('ads')
                    .where('ownerId', isEqualTo: currentUser!.uid)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text("Error loading ads: \${snapshot.error}"));
                  }

                  final docs = snapshot.data?.docs ?? [];
                  final activeDocs = docs.where((doc) => (doc.data() as Map<String, dynamic>)['status'] == 'active').toList();
                  final inactiveDocs = docs.where((doc) => (doc.data() as Map<String, dynamic>)['status'] != 'active').toList();

                  return TabBarView(
                    children: [
                      _buildAdList(activeDocs),
                      _buildAdList(inactiveDocs),
                    ],
                  );
                },
              ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: ReallyColors.primaryOrange,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text("Sell Ad", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UploadAdScreen()),
            );
          },
        ),
      ),
    );
  }
}

