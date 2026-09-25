import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/sanitizer.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:really/services/payment_service.dart';

class SignDispatchScreen extends StatefulWidget {
  final bool isInstall;

  const SignDispatchScreen({super.key, required this.isInstall});

  @override
  State<SignDispatchScreen> createState() => _SignDispatchScreenState();
}

class _SignDispatchScreenState extends State<SignDispatchScreen> {
  DateTime selectedDate = DateTime.now();
  // AM = 0 (morning), PM = 1 (afternoon) — replaces exact time picker
  int _selectedAmPm = 0;
  final TextEditingController pickupAddressController = TextEditingController();
  final TextEditingController dropoffAddressController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  bool _isPosting = false;

  // Opens Google Maps to validate the typed address visually
  Future<void> _previewAddressOnMap() async {
    // For installations, preview the dropoff/install address. For removal, preview pickup.
    final addr = widget.isInstall 
        ? dropoffAddressController.text.trim() 
        : pickupAddressController.text.trim();
    if (addr.isEmpty) return;
    final encoded = Uri.encodeComponent(addr);
    final mapsUrl = Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');
    if (await canLaunchUrl(mapsUrl)) {
      await launchUrl(mapsUrl, mode: LaunchMode.externalApplication);
    }
  }

  void _postSignJob() async {
    if (pickupAddressController.text.trim().isEmpty || dropoffAddressController.text.trim().isEmpty) {
      EasyLoading.showError('Please enter both the pickup and dropoff addresses.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isPosting = true);
    EasyLoading.show(status: 'Posting job...');

    try {
      final provider = context.read<AppProvider>();

      final brokerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final String brokerageName =
          brokerDoc.data()?['brokerageName'] ?? 'Independent';

      // Convert AM/PM selection to a representative hour (9 AM or 1 PM)
      final int preferredHour = _selectedAmPm == 0 ? 9 : 13;
      final DateTime fullDateTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        preferredHour,
        0,
      );

      final double charge = widget.isInstall
          ? PricingCalculator.signServiceCharge
          : 0.00; // pickup is free if we installed

      final double wranglerPayout =
          PricingCalculator.calculateWranglerPayout(isInstall: widget.isInstall);

      String? paymentIntentId;

      if (widget.isInstall) {
        if (user.email == null) {
          EasyLoading.dismiss();
          EasyLoading.showError("You must have an email to process payment.");
          setState(() => _isPosting = false);
          return;
        }

        paymentIntentId = await StripePaymentService().initPaymentSheet(
          email: user.email!,
          amount: charge,
          bookingId: "signJob_${DateTime.now().millisecondsSinceEpoch}",
        );

        if (paymentIntentId == null || paymentIntentId.isEmpty) {
          setState(() => _isPosting = false);
          return;
        }

        final paymentResult = await StripePaymentService().presentPaymentSheet();
        if (!paymentResult.success) {
          EasyLoading.showError(paymentResult.message ?? "Payment Failed");
          setState(() => _isPosting = false);
          return;
        }
        
        EasyLoading.show(status: 'Posting job...');
      }

      final newJobRef = await FirebaseFirestore.instance.collection('signJobs').add(
            Sanitizer.sanitizeMap({
              'brokerId': user.uid,
              'brokerName': provider.userName,
              'brokerageName': brokerageName,
              'isInstall': widget.isInstall,
              'jobType': widget.isInstall ? 'Sign Installation' : 'Sign Removal',
              'pickupAddress': pickupAddressController.text.trim(),
              'dropoffAddress': dropoffAddressController.text.trim(),
              'notes': notesController.text.trim(),
              'scheduledDateTime': fullDateTime,
              'charge': charge,
              'wranglerPayout': wranglerPayout,
              'paymentIntentId': paymentIntentId ?? '',
              'wranglerId': '',
              'wranglerName': '',
              'status': 'open',
              'createdAt': FieldValue.serverTimestamp(),
            }),
          );

      // Notify wranglers who have job notifications enabled (default: true)
      final wranglers = await FirebaseFirestore.instance
          .collection('users')
          .where('userType', isEqualTo: 'signWrangler')
          .get();

      for (final doc in wranglers.docs) {
        // Respect the wrangler's notification preference (default on)
        final bool notificationsOn = doc.data()['jobNotificationsEnabled'] ?? true;
        if (!notificationsOn) continue;

        await sendNotification(
          userId: doc.id,
          title: '📍 New Sign Job Available',
          message:
              '${widget.isInstall ? 'Installation' : 'Removal'} at ${widget.isInstall ? dropoffAddressController.text.trim() : pickupAddressController.text.trim()}. Tap to claim.',
          type: 'new_sign_job',
          bookingId: newJobRef.id,
        );
      }

      EasyLoading.dismiss();

      if (!mounted) return;

      showSuccessDialog(
        context: context,
        successMessage: widget.isInstall
            ? 'Sign installation job posted!\nAny available Wrangler will claim and confirm it.'
            : 'Sign removal job posted!\nA Wrangler will pick it up shortly.',
        onTap: () => openBrokerBottomTabsScreen(context),
      );
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError('Failed to post job: $e');
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isInstall = widget.isInstall;
    final String jobLabel = isInstall ? 'Sign Installation' : 'Sign Removal';
    final String chargeLabel = isInstall
        ? '\$${PricingCalculator.signServiceCharge.toStringAsFixed(2)}'
        : 'FREE';

    return Scaffold(
      appBar: AppBar(
        title: Text(jobLabel, style: const TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ReallyColors.deepBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ReallyColors.deepBlue.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: ReallyColors.deepBlue, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'How this works',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: ReallyColors.deepBlue,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isInstall
                          ? 'Post the date and location. Available Sign Wranglers will see the job and claim it. You\'ll be notified when a Wrangler accepts.'
                          : 'Sign removal is FREE as long as ReAlly handled the original installation. Post the location and a Wrangler will handle pickup.',
                      style: TextStyle(
                        fontSize: 13,
                        color: ReallyColors.deepBlue.withValues(alpha: 0.8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Charge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Service Charge',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    chargeLabel,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isInstall
                          ? ReallyColors.primaryOrange
                          : Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Date Picker
              const Text(
                'Preferred Date',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TableCalendar(
                firstDay: DateTime.now(),
                lastDay: DateTime(2030),
                focusedDay: selectedDate,
                selectedDayPredicate: (day) => isSameDay(selectedDate, day),
                onDaySelected: (selected, focused) {
                  setState(() => selectedDate = selected);
                },
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                        BorderSide(color: ReallyColors.deepBlue)),
                  ),
                  selectedDecoration: BoxDecoration(
                    color: ReallyColors.deepBlue,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // AM / PM Selector
              const Text(
                'Preferred Time',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ReallyColors.softBlueGrey, width: 0.5),
                ),
                child: Row(
                  children: [
                    _buildAmPmOption(label: '🌅  Morning (AM)', value: 0),
                    _buildAmPmOption(label: '☀️  Afternoon (PM)', value: 1),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _selectedAmPm == 0 ? 'Approximately 9:00 AM' : 'Approximately 1:00 PM',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),

              // Addresses
              InputField2(
                label: 'Pickup Address',
                hintText: 'Where should the sign be picked up from?',
                controller: pickupAddressController,
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              InputField2(
                label: widget.isInstall ? 'Install / Dropoff Address' : 'Return Address',
                hintText: widget.isInstall ? 'Where will the sign be installed?' : 'Where should the sign be returned?',
                controller: dropoffAddressController,
                maxLines: 2,
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _previewAddressOnMap,
                child: Row(
                  children: [
                    Icon(Icons.map_outlined, size: 14, color: ReallyColors.deepBlue),
                    const SizedBox(width: 4),
                    Text(
                      'Preview on Google Maps to verify address',
                      style: TextStyle(
                        fontSize: 12,
                        color: ReallyColors.deepBlue,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Notes
              InputField2(
                label: 'Notes (Optional)',
                hintText: 'Any special instructions for the Wrangler',
                controller: notesController,
                maxLines: 3,
              ),
              const SizedBox(height: 40),

              ActionButton(
                title: _isPosting ? 'Posting...' : 'Post Sign Job',
                onPressed: _isPosting ? null : _postSignJob,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmPmOption({required String label, required int value}) {
    final bool isSelected = _selectedAmPm == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedAmPm = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? ReallyColors.deepBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}
