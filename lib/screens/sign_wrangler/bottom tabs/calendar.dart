import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:really/components/secondary/for-broker/bookings_card.dart';
import 'package:really/screens/sign_wrangler/others/home/job_in_progress.dart';
import 'package:really/screens/sign_wrangler/others/home/job_pending.dart';
import 'package:really/utils/availability_service.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';

class WranglerCalendarScreen extends StatefulWidget {
  const WranglerCalendarScreen({super.key});

  @override
  State<WranglerCalendarScreen> createState() => _WranglerCalendarScreenState();
}

class _WranglerCalendarScreenState extends State<WranglerCalendarScreen> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final AvailabilityService _availabilityService = AvailabilityService();
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  List<String> _blockedDates = [];

  // Calendar state
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // View toggle: 0=list, 1=calendar jobs, 2=availability
  int _viewMode = 0;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadBlockedDates();
  }

  void _loadBlockedDates() {
    if (_uid == null) return;
    _availabilityService.getBlockedDates(_uid).listen((dates) {
      if (mounted) setState(() => _blockedDates = dates);
    });
  }

  Future<void> _toggleDay(DateTime day) async {
    if (_uid == null) return;
    try {
      final dayStr = _availabilityService.normalizeDay(day);
      final wasBlocked = _blockedDates.contains(dayStr);
      await _availabilityService.toggleAvailability(_uid, day);
      EasyLoading.showSuccess(wasBlocked ? '✅ Marked as Available' : '🚫 Marked as Unavailable');
    } catch (e) {
      EasyLoading.showError('Failed to update availability');
    }
  }

  // Get bookings for a specific day
  List<QueryDocumentSnapshot> _getBookingsForDay(
      DateTime day, List<QueryDocumentSnapshot> allBookings) {
    return allBookings.where((booking) {
      final data = booking.data() as Map<String, dynamic>;
      
      final Timestamp? ts = data['scheduledDateTime'];
      if (ts == null) return false;

      final DateTime bookingDate = ts.toDate();

      return isSameDay(bookingDate, day);
    }).toList();
  }

  void _showCalendarSyncDialog(BuildContext context) {
    if (_uid == null) return;
    final feedUrl = 'https://us-central1-really-7cf21.cloudfunctions.net/freelancerCalendarFeed?userId=$_uid';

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
              'Sync your scheduled ReAlly sign installations with Google Calendar, Apple Calendar, or Outlook to automatically prevent double booking with other clients.',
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
                              icon: Icons.list,
                              isSelected: _viewMode == 0,
                              onTap: () => setState(() => _viewMode = 0),
                            ),
                            _buildToggleButton(
                              icon: Icons.calendar_month,
                              isSelected: _viewMode == 1,
                              onTap: () => setState(() => _viewMode = 1),
                            ),
                            _buildToggleButton(
                              icon: Icons.event_busy_outlined,
                              isSelected: _viewMode == 2,
                              onTap: () => setState(() => _viewMode = 2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Content
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: firestore
                      .collection("signJobs")
                      .where("wranglerId",
                          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("No bookings found"));
                    }

                    final allBookings = snapshot.data!.docs;

                    if (_viewMode == 1) {
                      return _buildCalendarView(allBookings);
                    } else if (_viewMode == 2) {
                      return _buildAvailabilityCalendar();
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

  Widget _buildAvailabilityCalendar() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: ReallyColors.primaryOrange.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ReallyColors.primaryOrange.withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: ReallyColors.primaryOrange, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tap a date to mark yourself as unavailable. Orange dates are blocked and won\'t be offered jobs.',
                  style: TextStyle(fontSize: 12, color: ReallyColors.deepBlue, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TableCalendar(
              firstDay: DateTime.now(),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              onDaySelected: (selectedDay, focusedDay) async {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
                await _toggleDay(selectedDay);
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (ctx, day, focusedDay) {
                  final dayStr = _availabilityService.normalizeDay(day);
                  final isBlocked = _blockedDates.contains(dayStr);
                  if (isBlocked) {
                    return Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: ReallyColors.primaryOrange.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        border: Border.all(color: ReallyColors.primaryOrange, width: 1),
                      ),
                      child: Center(
                        child: Text(
                          '${day.day}',
                          style: const TextStyle(color: ReallyColors.primaryOrange, fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: ReallyColors.deepBlue.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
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
        ),
        if (_blockedDates.isNotEmpty) ...
          [
            const SizedBox(height: 12),
            Text(
              'Blocked days: ${_blockedDates.length}',
              style: const TextStyle(fontSize: 12, color: ReallyColors.semiTransparent2),
            ),
          ],
      ],
    );
  }

  Widget _buildBookingCard(QueryDocumentSnapshot bookingDoc) {
    final booking = bookingDoc.data() as Map<String, dynamic>;
    final Timestamp? ts = booking["scheduledDateTime"];
    if (ts == null) return const SizedBox.shrink();
    
    final DateTime date = ts.toDate();
    final String address = booking["address"] ?? "No Address";
    final String status = booking["status"] ?? "Unknown";

    return GestureDetector(
      onTap: () {
        if (status == "pending") {
          openNewScreen(context, JobPendingScreen(bookingId: bookingDoc.id));
        } else if (status == "in_progress") {
          openNewScreen(context, JobInProgressScreen(bookingId: bookingDoc.id));
        }
      },
      child: BookingsCard(
        address: address,
        type: "Sign Wrangler",
        status: status,
        date: DateFormat("E, MMM d 'at' h a").format(date).toLowerCase(),
      ),
    );
  }
}
