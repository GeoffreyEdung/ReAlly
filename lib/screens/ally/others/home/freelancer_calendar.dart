import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:really/components/secondary/for-freelancer/item_card.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/functions.dart';
import 'package:really/screens/ally/others/home/job_pending.dart';
import 'package:really/screens/ally/others/home/job_in_progress.dart';
import 'package:really/utils/availability_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class FreelancerBookingOverviewScreen extends StatefulWidget {
  const FreelancerBookingOverviewScreen({super.key});

  @override
  State<FreelancerBookingOverviewScreen> createState() =>
      _FreelancerBookingOverviewScreenState();
}

class _FreelancerBookingOverviewScreenState
    extends State<FreelancerBookingOverviewScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Calendar state
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // View toggle
  bool _isCalendarView = true; // Default to calendar for freelancers
  bool _isManageAvailabilityMode = false;
  final AvailabilityService _availabilityService = AvailabilityService();
  List<String> _blockedDates = [];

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
      if (data['serviceDateTime'] == null) return false;

      final Timestamp ts = data['serviceDateTime'];
      final DateTime bookingDate = ts.toDate();

      return isSameDay(bookingDate, day);
    }).toList();
  }

  void _showCalendarSyncDialog(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final feedUrl = 'https://us-central1-really-7cf21.cloudfunctions.net/freelancerCalendarFeed?userId=$uid';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.sync, color: ReallyColors.primaryOrange),
            SizedBox(width: 8),
            Text('Calendar Sync', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sync your scheduled ReAlly gigs with Google Calendar, Apple Calendar, or Outlook to automatically prevent double booking with other clients.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                feedUrl,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: feedUrl));
              Navigator.pop(ctx);
              EasyLoading.showSuccess('Calendar link copied!');
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Link'),
            style: ElevatedButton.styleFrom(
              backgroundColor: ReallyColors.primaryOrange,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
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
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, size: 20),
                        ),
                      ),
                      const SizedBox(width: 15),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "My Calendar",
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "View your scheduled services",
                            style: TextStyle(
                              fontSize: 14,
                              color: ReallyColors.semiTransparent2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Actions: Sync + Toggle
                  Row(
                    children: [
                      IconButton(
                        tooltip: "Sync to External Calendar",
                        icon: const Icon(Icons.sync, color: ReallyColors.primaryOrange),
                        onPressed: () => _showCalendarSyncDialog(context),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        decoration: BoxDecoration(
                          color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            _buildToggleButton(
                              icon: Icons.calendar_month,
                              isSelected: _isCalendarView,
                              onTap: () => setState(() => _isCalendarView = true),
                            ),
                            _buildToggleButton(
                              icon: Icons.list,
                              isSelected: !_isCalendarView,
                              onTap: () => setState(() => _isCalendarView = false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_isCalendarView) ...[
                const SizedBox(height: 15),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isManageAvailabilityMode = !_isManageAvailabilityMode;
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isManageAvailabilityMode ? Colors.red : Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red, width: _isManageAvailabilityMode ? 0 : 1),
                    ),
                    child: Center(
                      child: Text(
                        _isManageAvailabilityMode ? "DONE BLOCKING DATES" : "BLOCK OUT DATES",
                        style: TextStyle(
                          color: _isManageAvailabilityMode ? Colors.white : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isManageAvailabilityMode) ...[
                  const SizedBox(height: 10),
                  const Text(
                    "Tap any date below to block it from being booked.",
                    style: TextStyle(color: Colors.red, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
              const SizedBox(height: 30),

              // Content
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: firestore
                      .collection("bookings")
                      .where("freelancerId",
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allBookings = snapshot.hasData ? snapshot.data!.docs : <QueryDocumentSnapshot>[];

                    return StreamBuilder<List<String>>(
                      stream: _availabilityService.getBlockedDates(
                          FirebaseAuth.instance.currentUser?.uid ?? ""),
                      builder: (context, availSnapshot) {
                        _blockedDates = availSnapshot.data ?? [];

                        if (_isCalendarView) {
                          return _buildCalendarView(allBookings);
                        } else {
                          return _buildListView(allBookings);
                        }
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
            onDaySelected: (selectedDay, focusedDay) async {
              if (_isManageAvailabilityMode) {
                final uid = FirebaseAuth.instance.currentUser?.uid;
                if (uid != null) {
                  await _availabilityService.toggleAvailability(
                      uid, selectedDay);
                }
              } else {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              }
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
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                return _buildDayContainer(day);
              },
              selectedBuilder: (context, day, focusedDay) {
                return _buildDayContainer(day, isSelected: true);
              },
              todayBuilder: (context, day, focusedDay) {
                return _buildDayContainer(day, isToday: true);
              },
            ),
            calendarStyle: CalendarStyle(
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
                    "No sessions on ${DateFormat('MMM d, yyyy').format(_selectedDay!)}",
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
    final data = bookingDoc.data() as Map<String, dynamic>;

    return FreelancerItemCard(
      type: data['serviceTitle'] ?? "Untitled Job",
      address: data['serviceAddress'] ?? "No Address",
      price: "\$${(data['servicePrice'] ?? 0).toStringAsFixed(2)}",
      status: data['status'] ?? "Unknown",
      onTap: () {
        final bookingId = bookingDoc.id;
        final status = data['status'];
        if (status == 'Awaiting Approval') {
          openNewScreen(context, JobPendingScreen(bookingId: bookingId));
        } else if (status == 'In Progress') {
          openNewScreen(context, JobInProgressScreen(bookingId: bookingId));
        }
      },
    );
  }

  Widget _buildDayContainer(DateTime day, {bool isSelected = false, bool isToday = false}) {
    final dayStr = _availabilityService.normalizeDay(day);
    final isBlocked = _blockedDates.contains(dayStr);
    
    Color textColor = Theme.of(context).colorScheme.onSurface;
    Color bgColor = Colors.transparent;
    BoxBorder? border;

    if (isBlocked) {
      textColor = Colors.red;
      bgColor = Colors.red.withValues(alpha: 0.1);
      border = Border.all(color: Colors.red, width: 1.5);
    } else if (isSelected) {
      textColor = Colors.white;
      bgColor = ReallyColors.deepBlue;
    } else if (isToday) {
      textColor = Colors.white;
      bgColor = ReallyColors.deepBlue.withValues(alpha: 0.4);
    }

    return Container(
      margin: const EdgeInsets.all(6.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: border,
      ),
      child: Text(
        '${day.day}',
        style: TextStyle(
          color: textColor,
          fontWeight: (isBlocked || isSelected || isToday) ? FontWeight.bold : FontWeight.normal,
          decoration: isBlocked ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}
