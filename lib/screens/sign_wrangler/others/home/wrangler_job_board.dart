import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/job_map.dart';
import 'package:really/utils/app_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/functions.dart';

class WranglerJobBoardScreen extends StatefulWidget {
  const WranglerJobBoardScreen({super.key});

  @override
  State<WranglerJobBoardScreen> createState() => _WranglerJobBoardScreenState();
}

class _WranglerJobBoardScreenState extends State<WranglerJobBoardScreen> {
  DateTime? _selectedFilterDate;

  void _updateDateFilter(DateTime date) {
    setState(() {
      _selectedFilterDate = DateTime(date.year, date.month, date.day);
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Jobs', style: TextStyle(fontSize: 18)),
        actions: [
          IconButton(
            icon: Icon(
              Icons.calendar_month,
              color: _selectedFilterDate != null ? ReallyColors.primaryOrange : null,
            ),
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _selectedFilterDate ?? DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                _updateDateFilter(date);
              }
            },
          ),
          if (_selectedFilterDate != null)
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.red),
              onPressed: () {
                setState(() => _selectedFilterDate = null);
              },
            ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('signJobs')
            .where('status', isEqualTo: 'open')
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allDocs = snapshot.data?.docs ?? [];
          var docs = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['scheduledDateTime'] as Timestamp?;
            if (ts == null) return false;
            
            final dt = ts.toDate();
            
            // 1. Drop expired jobs (scheduled strictly before today, e.g. yesterday or earlier)
            final now = DateTime.now();
            final startOfToday = DateTime(now.year, now.month, now.day);
            final jobDate = DateTime(dt.year, dt.month, dt.day);
            if (jobDate.isBefore(startOfToday)) {
              return false;
            }
            
            // 2. Apply calendar date filter if set
            if (_selectedFilterDate != null) {
              if (dt.year != _selectedFilterDate!.year ||
                  dt.month != _selectedFilterDate!.month ||
                  dt.day != _selectedFilterDate!.day) {
                return false;
              }
            }
            
            return true;
          }).toList();

          docs.sort((a, b) {
            final tsA = (a.data() as Map<String, dynamic>)['scheduledDateTime'] as Timestamp?;
            final tsB = (b.data() as Map<String, dynamic>)['scheduledDateTime'] as Timestamp?;
            if (tsA == null || tsB == null) return 0;
            return tsA.compareTo(tsB);
          });

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'No open jobs right now',
                    style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'If you tapped a notification, the job may have\nalready been claimed by another Wrangler.\nCheck back soon for new jobs.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final jobId = docs[index].id;
              return _SignJobCard(jobId: jobId, data: data);
            },
          );
        },
      ),
    );
  }
}

class _SignJobCard extends StatefulWidget {
  final String jobId;
  final Map<String, dynamic> data;

  const _SignJobCard({required this.jobId, required this.data});

  @override
  State<_SignJobCard> createState() => _SignJobCardState();
}

class _SignJobCardState extends State<_SignJobCard> {
  bool _isClaiming = false;

  Future<void> _claimJob() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isClaiming = true);
    EasyLoading.show(status: 'Claiming job...');

    try {
      final wranglerName =
          context.read<AppProvider>().userName;

      await FirebaseFirestore.instance
          .collection('signJobs')
          .doc(widget.jobId)
          .update(Sanitizer.sanitizeMap({
            'wranglerId': user.uid,
            'wranglerName': wranglerName,
            'status': 'claimed',
            'claimedAt': FieldValue.serverTimestamp(),
          }));

      // Notify the Broker
      final brokerId = widget.data['brokerId'] as String? ?? '';
      if (brokerId.isNotEmpty) {
        await sendNotification(
          userId: brokerId,
          title: 'Wrangler Claimed Your Sign Job',
          message:
              '$wranglerName has claimed your ${widget.data['jobType']} job at ${widget.data['address']}.',
          type: 'sign_claimed',
          bookingId: widget.jobId,
          collection: 'signJobs',
        );
      }
      
      // Remove the open job notifications for all wranglers
      await removeJobNotifications(widget.jobId);

      EasyLoading.dismiss();
      if (!mounted) return;
      EasyLoading.showSuccess('Job claimed! You\'ll see it in your jobs list.');
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to claim job: $e');
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isInstall = widget.data['isInstall'] as bool? ?? true;
    
    String? mainAddress = widget.data['address'] as String?;
    String? pAddress = widget.data['pickupAddress'] as String?;
    String? dropoffAddress = widget.data['dropoffAddress'] as String?;
    String address = '';
    
    if (isInstall) {
      address = mainAddress ?? dropoffAddress ?? 'No address';
    } else {
      address = pAddress ?? mainAddress ?? 'No address';
    }
    if (address.isEmpty) address = 'No address';

    final String brokerageName =
        widget.data['brokerageName'] as String? ?? 'Unknown Brokerage';
    final double payout =
        (widget.data['wranglerPayout'] as num? ?? 0).toDouble();
    final DateTime? scheduledDateTime =
        (widget.data['scheduledDateTime'] as Timestamp?)?.toDate();
    final String formattedDate = scheduledDateTime != null
        ? DateFormat('EEE, MMM d • h:mm a').format(scheduledDateTime)
        : 'Date TBD';

    final String notes = widget.data['notes'] as String? ?? '';
    final String pickupAddress = widget.data['pickupAddress'] as String? ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isInstall
              ? ReallyColors.primaryOrange.withValues(alpha: 0.3)
              : ReallyColors.deepBlue.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () async {
                final String targetAddr =
                    address.isNotEmpty && address != 'No address'
                        ? address
                        : pickupAddress;
                final Uri mapUrl = (pickupAddress.isNotEmpty &&
                        pickupAddress != 'No address' &&
                        address.isNotEmpty &&
                        address != 'No address')
                    ? Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(pickupAddress)}&destination=${Uri.encodeComponent(address)}')
                    : Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(targetAddr)}');
                if (await canLaunchUrl(mapUrl)) {
                  await launchUrl(mapUrl, mode: LaunchMode.externalApplication);
                }
              },
              child: JobMap(
                pickupAddress: pickupAddress,
                dropoffAddress: address,
                height: 150, // smaller height for the card
              ),
            ),
            const SizedBox(height: 16),
            // Job Type Badge + Payout
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isInstall
                        ? ReallyColors.primaryOrange.withValues(alpha: 0.1)
                        : ReallyColors.deepBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isInstall
                            ? Icons.home_work_outlined
                            : Icons.remove_circle_outline,
                        size: 14,
                        color: isInstall
                            ? ReallyColors.primaryOrange
                            : ReallyColors.deepBlue,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isInstall ? 'Sign Installation' : 'Sign Removal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isInstall
                              ? ReallyColors.primaryOrange
                              : ReallyColors.deepBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Your Payout',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade500),
                    ),
                    Text(
                      '\$${payout.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Pickup Address (if present)
            if (pickupAddress.isNotEmpty && pickupAddress != 'No address') ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.trip_origin,
                      size: 14, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        final url = Uri.parse(
                            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(pickupAddress)}');
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                      },
                      child: Text(
                        'Pickup: $pickupAddress',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ReallyColors.deepBlue,
                            decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],

            // Drop-off / Install Address
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on,
                    size: 16,
                    color: isInstall
                        ? ReallyColors.primaryOrange
                        : Colors.red.shade600),
                const SizedBox(width: 6),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final url = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      }
                    },
                    child: Text(
                      '${isInstall ? "Install" : "Drop-off"}: $address',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: ReallyColors.deepBlue,
                          decoration: TextDecoration.underline),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.directions,
                      color: ReallyColors.primaryOrange, size: 20),
                  onPressed: () async {
                    final String targetAddr =
                        address.isNotEmpty && address != 'No address'
                            ? address
                            : pickupAddress;
                    final Uri mapUrl = (pickupAddress.isNotEmpty &&
                            pickupAddress != 'No address' &&
                            address.isNotEmpty &&
                            address != 'No address')
                        ? Uri.parse(
                            'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(pickupAddress)}&destination=${Uri.encodeComponent(address)}')
                        : Uri.parse(
                            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(targetAddr)}');
                    if (await canLaunchUrl(mapUrl)) {
                      await launchUrl(mapUrl,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  tooltip: 'Get Directions / Route',
                )
              ],
            ),
            const SizedBox(height: 8),

            // Date
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  formattedDate,
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Brokerage
            Row(
              children: [
                const Icon(Icons.business_outlined,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  brokerageName,
                  style: TextStyle(
                      fontSize: 13, color: Colors.grey.shade600),
                ),
              ],
            ),

            if (notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes_outlined,
                      size: 14, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      notes,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),



            // Claim Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isClaiming ? null : _claimJob,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ReallyColors.deepBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _isClaiming ? 'Claiming...' : 'Claim This Job',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
