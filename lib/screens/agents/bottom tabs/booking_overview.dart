import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import 'package:really/components/secondary/for-agents/bookings_card.dart';
import 'package:really/utils/images.dart';
import 'package:really/utils/really_colors.dart';

class BookingOverviewScreen extends StatefulWidget {
  const BookingOverviewScreen({super.key});

  @override
  State<BookingOverviewScreen> createState() => _BookingOverviewScreenState();
}

class _BookingOverviewScreenState extends State<BookingOverviewScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Booking Overview",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Review all your upcoming and past bookings in one place.",
                style: TextStyle(
                  fontSize: 14,
                  color: ReallyColors.semiTransparent2,
                ),
              ),
              const SizedBox(height: 50),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                    stream: firestore.collection("bookings").snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(child: Text("No bookings found"));
                      }

                      final bookings = snapshot.data!.docs;

                      return ListView.builder(
                        itemCount: bookings.length,
                        itemBuilder: (context, index) {
                          final booking =
                              bookings[index].data() as Map<String, dynamic>;

                          final Timestamp ts = booking["serviceDateTime"];
                          final DateTime date = ts.toDate();

                          return BookingsCard(
                            address: booking["serviceAddress"],
                            type: booking["freelancerType"],
                            status: booking["status"],
                            date: DateFormat("E, MMM d 'at' h a")
                                .format(date)
                                .toLowerCase(),
                          );
                        },
                      );
                    }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
