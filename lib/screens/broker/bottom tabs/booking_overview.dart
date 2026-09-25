import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:rxdart/rxdart.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:really/components/primary/message_dialog.dart';
import 'package:really/components/secondary/for-broker/bookings_card.dart';
import 'package:really/screens/common/chat_screen.dart';
import 'package:really/screens/broker/others/home/job_review.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/functions.dart';

class BookingOverviewScreen extends StatefulWidget {
  const BookingOverviewScreen({super.key});

  @override
  State<BookingOverviewScreen> createState() => _BookingOverviewScreenState();
}

class _BookingOverviewScreenState extends State<BookingOverviewScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Calendar state
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // View toggle
  bool _isCalendarView = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  // Get bookings for a specific day
  List<QueryDocumentSnapshot> _getBookingsForDay(
      DateTime day, List<QueryDocumentSnapshot> allBookings) {
    return allBookings.where((booking) {
      final data = booking.data() as Map<String, dynamic>;
      
      final Timestamp? ts = data['serviceDateTime'] ?? data['scheduledDateTime'];
      if (ts == null) return false;

      final DateTime bookingDate = ts.toDate();

      return isSameDay(bookingDate, day);
    }).toList();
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Booking Overview",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Review all your bookings",
                        style: TextStyle(
                          fontSize: 14,
                          color: ReallyColors.semiTransparent2,
                        ),
                      ),
                    ],
                  ),

                  // Toggle Button
                  Container(
                    decoration: BoxDecoration(
                      color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        _buildToggleButton(
                          icon: Icons.list,
                          isSelected: !_isCalendarView,
                          onTap: () => setState(() => _isCalendarView = false),
                        ),
                        _buildToggleButton(
                          icon: Icons.calendar_month,
                          isSelected: _isCalendarView,
                          onTap: () => setState(() => _isCalendarView = true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Content
              Expanded(
                child: StreamBuilder<List<QueryDocumentSnapshot>>(
                  stream: Rx.combineLatest2(
                    firestore
                        .collection("bookings")
                        .where("agentId",
                            isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                        .snapshots(),
                    firestore
                        .collection("signJobs")
                        .where("brokerId",
                            isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                        .snapshots(),
                    (QuerySnapshot bookings, QuerySnapshot signJobs) {
                      return [...bookings.docs, ...signJobs.docs];
                    },
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            "Error loading bookings: ${snapshot.error}",
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text("No bookings found"));
                    }

                    final allBookings = snapshot.data!;

                    if (_isCalendarView) {
                      return _buildCalendarView(allBookings);
                    } else {
                      return _buildListView(allBookings);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton({
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? ReallyColors.deepBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : ReallyColors.semiTransparent2,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildCalendarView(List<QueryDocumentSnapshot> allBookings) {
    final selectedDayBookings = _selectedDay != null
        ? _getBookingsForDay(_selectedDay!, allBookings)
        : <QueryDocumentSnapshot>[];

    return Column(
      children: [
        // Calendar
        Container(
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
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            eventLoader: (day) {
              return _getBookingsForDay(day, allBookings);
            },
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: ReallyColors.deepBlue.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: ReallyColors.deepBlue,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: ReallyColors.deepBlue,
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Selected Day's Bookings
        Expanded(
          child: selectedDayBookings.isEmpty
              ? Center(
                  child: Text(
                    "No bookings on ${DateFormat('MMM d, yyyy').format(_selectedDay!)}",
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  itemCount: selectedDayBookings.length,
                  itemBuilder: (context, index) {
                    return _buildBookingCard(selectedDayBookings[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildListView(List<QueryDocumentSnapshot> allBookings) {
    return ListView.builder(
      itemCount: allBookings.length,
      itemBuilder: (context, index) {
        return _buildBookingCard(allBookings[index]);
      },
    );
  }

  Widget _buildBookingCard(QueryDocumentSnapshot bookingDoc) {
    final booking = bookingDoc.data() as Map<String, dynamic>;
    final Timestamp? ts = booking["serviceDateTime"] ?? booking["scheduledDateTime"];
    
    // Fallback date if null
    final DateTime date = ts?.toDate() ?? DateTime.now();
    final String dateString = ts != null 
        ? DateFormat("E, MMM d 'at' h a").format(date).toLowerCase()
        : "Pending Schedule";

    final String type = booking["jobType"] ?? booking["freelancerType"] ?? "Sign Wrangler";
    
    final bool isSignJob = booking.containsKey("wranglerId") || (booking.containsKey("brokerId") && !booking.containsKey("agentId"));
    
    String address = "No Address";
    if (isSignJob) {
      if (type.toLowerCase().contains("install")) {
        address = booking["dropoffAddress"] ?? booking["address"] ?? "No Address";
      } else {
        address = booking["pickupAddress"] ?? booking["address"] ?? "No Address";
      }
    } else {
      address = booking["serviceAddress"] ?? booking["address"] ?? "No Address";
    }

    final String chatCollection = isSignJob ? 'signJobs' : 'bookings';
    String? otherPartyId = booking["freelancerId"];
    if (otherPartyId == null || otherPartyId.isEmpty) {
      otherPartyId = booking["wranglerId"];
    }
    final String otherPartyName = booking["freelancerName"] ?? booking["wranglerName"] ?? "Freelancer";

    return GestureDetector(
      onTap: () {
        // Active statuses — covers both booking statuses and signJob statuses
        final isActive = booking["status"] == "Pending Approval" ||
            booking["status"] == "In Progress" ||
            booking["status"] == "Sign Picked Up" ||
            booking["status"] == "Awaiting Approval" ||
            booking["status"] == "pending_acceptance" ||
            booking["status"] == "in_progress" ||
            booking["status"] == "open";

        final isCompleted = booking["status"] == "Completed" ||
            booking["status"] == "completed";

        if (isActive) {
          openNewScreen(
            context,
            JobReviewScreen(
              bookingId: bookingDoc.id,
              collection: chatCollection,
            ),
          );
        } else if (isCompleted && otherPartyId != null) {
          _showSaveAllyDialog(context, otherPartyId);
        } else if (otherPartyId != null) {
          openNewScreen(
            context,
            ChatScreen(
              jobId: bookingDoc.id,
              otherPartyName: otherPartyName,
              collection: chatCollection,
              receiverId: otherPartyId,
            ),
          );
        }
      },
      child: BookingsCard(
        address: address,
        type: type,
        status: booking["status"],
        date: dateString,
      ),
    );
  }

  void _showSaveAllyDialog(BuildContext context, String freelancerId) async {
    final confirmed = await showMessageDialog(
      context: context,
      title: "Save as My Ally?",
      message:
          "Would you like to save this Ally to your team? You'll pay lower fees (10% vs 20%) on future bookings with them.",
      isConfirmation: true,
      buttonText: "Yes, Save Ally",
    );

    if (confirmed == true) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .collection("saved_allies")
            .doc(freelancerId)
            .set(Sanitizer.sanitizeMap({
          "savedAt": FieldValue.serverTimestamp(),
          "allyId": freelancerId,
        }));
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Ally Saved!")));
      }
    }
  }
}
