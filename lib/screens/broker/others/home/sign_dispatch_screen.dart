import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
import 'package:really/utils/location_service.dart';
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
  final TextEditingController dropoffAddressController =
      TextEditingController();
  final TextEditingController notesController = TextEditingController();
  final FocusNode _pickupFocusNode = FocusNode();
  final FocusNode _dropoffFocusNode = FocusNode();

  bool _isPosting = false;
  double _customSignPrice = PricingCalculator.signServiceCharge;
  bool _reAllyInstalled = true; // default true for removals
  bool _priorInstallVerified = false;
  String? _priorInstallJobId;
  bool _isCheckingPriorInstall = false;
  bool _hasCheckedPriorInstall = false;
  double _distanceMiles = 0.0;
  double _distanceFee = 0.0;
  bool _isCalculatingDistance = false;

  @override
  void initState() {
    super.initState();
    _loadBrokerCustomPricing();
    _pickupFocusNode.addListener(() {
      if (!_pickupFocusNode.hasFocus) {
        _calculateDistanceFee();
        if (!widget.isInstall) {
          _checkPriorInstallation();
        }
      }
    });
    _dropoffFocusNode.addListener(() {
      if (!_dropoffFocusNode.hasFocus) {
        _calculateDistanceFee();
      }
    });
  }

  @override
  void dispose() {
    pickupAddressController.dispose();
    dropoffAddressController.dispose();
    notesController.dispose();
    _pickupFocusNode.dispose();
    _dropoffFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadBrokerCustomPricing() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && mounted) {
        final customRate = doc.data()?['customSignPrice'];
        if (customRate != null && (customRate is num) && customRate > 0) {
          setState(() {
            _customSignPrice = customRate.toDouble();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _calculateDistanceFee() async {
    final pickup = pickupAddressController.text.trim();
    final dropoff = dropoffAddressController.text.trim();
    if (pickup.isEmpty || dropoff.isEmpty) {
      if (mounted && (_distanceMiles != 0.0 || _distanceFee != 0.0)) {
        setState(() {
          _distanceMiles = 0.0;
          _distanceFee = 0.0;
        });
      }
      return;
    }

    setState(() => _isCalculatingDistance = true);
    try {
      final service = LocationService();
      final p1 = await service.getCoordinatesFromAddress(pickup);
      final p2 = await service.getCoordinatesFromAddress(dropoff);
      if (p1 != null && p2 != null) {
        final miles = service.calculateDistanceInMiles(p1, p2);
        final fee = PricingCalculator.calculateDistanceSurcharge(miles);
        if (mounted) {
          setState(() {
            _distanceMiles = miles;
            _distanceFee = fee;
            _isCalculatingDistance = false;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isCalculatingDistance = false);
    }
  }

  Future<void> _checkPriorInstallation() async {
    if (widget.isInstall) return;
    final address = pickupAddressController.text.trim();
    if (address.isEmpty) {
      if (mounted) {
        setState(() {
          _priorInstallVerified = false;
          _priorInstallJobId = null;
          _hasCheckedPriorInstall = false;
          _isCheckingPriorInstall = false;
        });
      }
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (mounted) setState(() => _isCheckingPriorInstall = true);

    try {
      final snap = await FirebaseFirestore.instance
          .collection('signJobs')
          .where('brokerId', isEqualTo: user.uid)
          .where('isInstall', isEqualTo: true)
          .get();

      String cleanAddr(String s) {
        return s
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
      }

      final targetClean = cleanAddr(address);
      final numberMatch = RegExp(r'^\d+').firstMatch(targetClean);
      final houseNumber = numberMatch?.group(0);

      bool matched = false;
      String? matchedId;

      for (final doc in snap.docs) {
        final data = doc.data();
        final dropoff = (data['dropoffAddress'] ?? '') as String;
        final cleanDropoff = cleanAddr(dropoff);

        if (cleanDropoff.isEmpty) continue;

        if (cleanDropoff == targetClean ||
            cleanDropoff.contains(targetClean) ||
            targetClean.contains(cleanDropoff)) {
          matched = true;
          matchedId = doc.id;
          break;
        }

        if (houseNumber != null && cleanDropoff.startsWith(houseNumber)) {
          final targetWords =
              targetClean.split(' ').where((w) => w.length > 2).toList();
          final dropoffWords =
              cleanDropoff.split(' ').where((w) => w.length > 2).toSet();
          int common =
              targetWords.where((w) => dropoffWords.contains(w)).length;
          if (common >= 2) {
            matched = true;
            matchedId = doc.id;
            break;
          }
        }
      }

      if (mounted) {
        setState(() {
          _priorInstallVerified = matched;
          _priorInstallJobId = matchedId;
          _hasCheckedPriorInstall = true;
          _isCheckingPriorInstall = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isCheckingPriorInstall = false);
      }
    }
  }

  double get _baseCharge {
    if (widget.isInstall) {
      return _customSignPrice;
    }
    return _reAllyInstalled ? 0.00 : _customSignPrice;
  }

  double get _totalCharge => _baseCharge + _distanceFee;

  // Opens Google Maps to validate the typed address visually
  Future<void> _previewAddressOnMap() async {
    // For installations, preview the dropoff/install address. For removal, preview pickup.
    final addr = widget.isInstall
        ? dropoffAddressController.text.trim()
        : pickupAddressController.text.trim();
    if (addr.isEmpty) return;
    final encoded = Uri.encodeComponent(addr);
    final mapsUrl =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');
    if (await canLaunchUrl(mapsUrl)) {
      await launchUrl(mapsUrl, mode: LaunchMode.externalApplication);
    }
  }

  void _postSignJob() async {
    if (pickupAddressController.text.trim().isEmpty ||
        dropoffAddressController.text.trim().isEmpty) {
      EasyLoading.showError(
          'Please enter both the pickup and dropoff addresses.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isPosting = true);
    EasyLoading.show(status: 'Calculating transit & verifying...');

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

      // Verify prior installation if removal
      if (!widget.isInstall && _reAllyInstalled && !_hasCheckedPriorInstall) {
        await _checkPriorInstallation();
      }

      // Verify distance surcharge before charging
      await _calculateDistanceFee();

      final double charge = _totalCharge;
      final double basePayout = (widget.isInstall || !_reAllyInstalled)
          ? PricingCalculator.calculateWranglerPayout(isInstall: true)
          : PricingCalculator.calculateWranglerPayout(isInstall: false);
      // Allocate distance fee directly to wrangler payout to compensate for transit
      final double wranglerPayout = basePayout + _distanceFee;

      String? paymentIntentId;

      if (charge > 0) {
        if (user.email == null) {
          EasyLoading.dismiss();
          EasyLoading.showError("You must have an email to process payment.");
          setState(() => _isPosting = false);
          return;
        }

        EasyLoading.show(status: 'Initializing payment...');
        paymentIntentId = await StripePaymentService().initPaymentSheet(
          email: user.email!,
          amount: charge,
          bookingId: "signJob_${DateTime.now().millisecondsSinceEpoch}",
        );

        if (paymentIntentId == null || paymentIntentId.isEmpty) {
          setState(() => _isPosting = false);
          return;
        }

        final paymentResult =
            await StripePaymentService().presentPaymentSheet();
        if (!paymentResult.success) {
          EasyLoading.showError(paymentResult.message ?? "Payment Failed");
          setState(() => _isPosting = false);
          return;
        }

        EasyLoading.show(status: 'Posting job...');
      }

      final String jobTypeTitle = widget.isInstall
          ? 'Sign Installation'
          : (_reAllyInstalled ? 'Sign Removal' : 'Standalone Sign Removal');

      final newJobRef =
          await FirebaseFirestore.instance.collection('signJobs').add(
                Sanitizer.sanitizeMap({
                  'brokerId': user.uid,
                  'brokerName': provider.userName,
                  'brokerageName': brokerageName,
                  'isInstall': widget.isInstall,
                  'reAllyInstalled': widget.isInstall ? true : _reAllyInstalled,
                  'verifiedPriorInstall': widget.isInstall
                      ? false
                      : (_reAllyInstalled ? _priorInstallVerified : false),
                  'priorInstallJobId':
                      widget.isInstall ? '' : (_priorInstallJobId ?? ''),
                  'installReviewRequired': (!widget.isInstall &&
                      _reAllyInstalled &&
                      !_priorInstallVerified),
                  'jobType': jobTypeTitle,
                  'pickupAddress': pickupAddressController.text.trim(),
                  'dropoffAddress': dropoffAddressController.text.trim(),
                  'notes': notesController.text.trim(),
                  'scheduledDateTime': fullDateTime,
                  'charge': charge,
                  'baseCharge': _baseCharge,
                  'distanceFee': _distanceFee,
                  'distanceMiles': _distanceMiles,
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
        final bool notificationsOn =
            doc.data()['jobNotificationsEnabled'] ?? true;
        if (!notificationsOn) continue;

        await sendNotification(
          userId: doc.id,
          title: 'New Sign Job Available',
          message:
              '$jobTypeTitle at ${widget.isInstall ? dropoffAddressController.text.trim() : pickupAddressController.text.trim()}. Tap to claim.',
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
            : (_reAllyInstalled
                ? 'Sign removal job posted!\nA Wrangler will pick it up shortly.'
                : 'Standalone sign removal job posted!\nA Wrangler will pick up and return the sign.'),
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
                          : 'Sign removal is complimentary when ReAlly handled the original installation. For non-ReAlly or standalone signs, a standard service fee applies.',
                      style: TextStyle(
                        fontSize: 13,
                        color: ReallyColors.deepBlue.withValues(alpha: 0.8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Removal Type Selector (only for Removals)
              if (!isInstall) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _reAllyInstalled
                          ? ReallyColors.deepBlue
                          : ReallyColors.primaryOrange,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Was this sign installed through ReAlly?',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () {
                          setState(() => _reAllyInstalled = true);
                          if (!_hasCheckedPriorInstall &&
                              pickupAddressController.text.trim().isNotEmpty) {
                            _checkPriorInstallation();
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 4),
                          child: Row(
                            children: [
                              Icon(
                                _reAllyInstalled
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: _reAllyInstalled
                                    ? ReallyColors.deepBlue
                                    : Colors.grey,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Yes, ReAlly installed this sign',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13)),
                                    SizedBox(height: 2),
                                    Text(
                                        'Complimentary bundled removal (\$0.00)',
                                        style: TextStyle(
                                            fontSize: 12, color: Colors.green)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_reAllyInstalled) ...[
                        const SizedBox(height: 4),
                        if (_isCheckingPriorInstall)
                          Padding(
                            padding: const EdgeInsets.only(
                                left: 30, top: 4, bottom: 6),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: ReallyColors.deepBlue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Verifying prior installation in your history...',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: ReallyColors.deepBlue
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (_hasCheckedPriorInstall &&
                            _priorInstallVerified)
                          Container(
                            margin: const EdgeInsets.only(
                                left: 30, top: 4, bottom: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.green.withValues(alpha: 0.3)),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.check_circle_outline,
                                    color: Colors.green, size: 15),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Verified: Prior ReAlly installation found on file for this address.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.green,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (_hasCheckedPriorInstall &&
                            !_priorInstallVerified)
                          Container(
                            margin: const EdgeInsets.only(
                                left: 30, top: 4, bottom: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: Colors.amber.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.info_outline,
                                    color: Colors.amber.shade900, size: 15),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'No matching prior installation found in your account history for this address. You may still submit for complimentary removal; our operations team will review prior install records.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.amber.shade900,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      const Divider(height: 12),
                      InkWell(
                        onTap: () => setState(() => _reAllyInstalled = false),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 4),
                          child: Row(
                            children: [
                              Icon(
                                !_reAllyInstalled
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: !_reAllyInstalled
                                    ? ReallyColors.primaryOrange
                                    : Colors.grey,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                        'No, another company or agent installed it',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13)),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Standalone removal & return (\$${_customSignPrice.toStringAsFixed(2)})',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Cost Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: ReallyColors.softBlueGrey, width: 0.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isInstall
                              ? 'Sign Installation Service'
                              : (_reAllyInstalled
                                  ? 'Bundled Sign Removal'
                                  : 'Standalone Sign Removal'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          _baseCharge == 0.0
                              ? 'FREE'
                              : '\$${_baseCharge.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _baseCharge == 0.0
                                ? Colors.green
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    if (_distanceFee > 0 || _isCalculatingDistance) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.route,
                                  size: 14, color: ReallyColors.primaryOrange),
                              const SizedBox(width: 4),
                              Text(
                                _isCalculatingDistance
                                    ? 'Calculating transit distance...'
                                    : 'Distance Surcharge (${_distanceMiles.toStringAsFixed(1)} mi)',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: ReallyColors.primaryOrange,
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                          _isCalculatingDistance
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: ReallyColors.primaryOrange),
                                )
                              : Text(
                                  '+\$${_distanceFee.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: ReallyColors.primaryOrange,
                                  ),
                                ),
                        ],
                      ),
                      if (!_isCalculatingDistance) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Standard coverage is 25 miles. Overages are billed at \$${PricingCalculator.distanceSurchargePerMile.toStringAsFixed(2)}/mile.',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ],
                    ],
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Due',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _totalCharge == 0.0
                              ? 'FREE'
                              : '\$${_totalCharge.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _totalCharge == 0.0
                                ? Colors.green
                                : ReallyColors.primaryOrange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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
                  border:
                      Border.all(color: ReallyColors.softBlueGrey, width: 0.5),
                ),
                child: Row(
                  children: [
                    _buildAmPmOption(
                      label: 'Morning (AM)',
                      svgAsset: 'assets/icons/sunrise.svg',
                      value: 0,
                    ),
                    _buildAmPmOption(
                      label: 'Afternoon (PM)',
                      svgAsset: 'assets/icons/sun.svg',
                      value: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _selectedAmPm == 0
                    ? 'Approximately 9:00 AM'
                    : 'Approximately 1:00 PM',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),

              // Addresses
              InputField2(
                label: 'Pickup Address',
                hintText: 'Where should the sign be picked up from?',
                controller: pickupAddressController,
                focusNode: _pickupFocusNode,
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              InputField2(
                label: widget.isInstall
                    ? 'Install / Dropoff Address'
                    : 'Return Address',
                hintText: widget.isInstall
                    ? 'Where will the sign be installed?'
                    : 'Where should the sign be returned?',
                controller: dropoffAddressController,
                focusNode: _dropoffFocusNode,
                maxLines: 2,
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _previewAddressOnMap,
                child: Row(
                  children: [
                    Icon(Icons.map_outlined,
                        size: 14, color: ReallyColors.deepBlue),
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

  Widget _buildAmPmOption({
    required String label,
    required String svgAsset,
    required int value,
  }) {
    final bool isSelected = _selectedAmPm == value;
    final Color contentColor = isSelected ? Colors.white : Colors.grey.shade600;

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                svgAsset,
                width: 18,
                height: 18,
                colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: contentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
