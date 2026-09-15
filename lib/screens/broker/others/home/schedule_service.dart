import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/address_autocomplete.dart';
import 'package:really/components/primary/input_field2.dart';
import 'package:really/screens/broker/others/home/payment_summary.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:really/utils/availability_service.dart';
import 'package:really/utils/pricing_calculator.dart';

class ScheduleServiceScreen extends StatefulWidget {
  const ScheduleServiceScreen({super.key});

  @override
  State<ScheduleServiceScreen> createState() => _ScheduleServiceScreenState();
}

class _ScheduleServiceScreenState extends State<ScheduleServiceScreen> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay? selectedTime;
  bool needSignInstalled = false;
  bool differentSignDate = false;
  DateTime signInstallDate = DateTime.now();
  TimeOfDay? signInstallTime;
  final TextEditingController titleController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController pickupAddressController = TextEditingController();
  final TextEditingController instructionsController = TextEditingController();

  final AvailabilityService _availabilityService = AvailabilityService();
  bool _isAvailable = true;
  bool _isCheckingAvailability = false;
  List<String> _blockedDates = [];

  Future<void> _checkAvailability(DateTime date) async {
    final provider = context.read<AppProvider>();
    if (provider.freelancerId.isEmpty) return;

    setState(() => _isCheckingAvailability = true);
    
    try {
      final available = await _availabilityService.isAvailable(provider.freelancerId, date);
      if (mounted) {
        setState(() {
          _isAvailable = available;
          _isCheckingAvailability = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAvailable = true; // Fallback so they can at least proceed
          _isCheckingAvailability = false;
        });
      }
    }
  }

  void _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) {
      setState(() {
        selectedTime = picked;
      });
    }
  }

  void _pickSignTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: signInstallTime ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) {
      setState(() {
        signInstallTime = picked;
      });
    }
  }

  @override
  void initState() {
    super.initState();

    final provider = context.read<AppProvider>();

    // Pre-fill the fields with whatever the user entered earlier
    addressController.text = provider.serviceAddress != ""
        ? provider.serviceAddress
        : provider.propertyAddress; // fallback to property address

    pickupAddressController.text = provider.pickupAddress;

    instructionsController.text = provider.serviceDescription != ""
        ? provider.serviceDescription
        : provider.propertyDescription; // fallback to property description
    titleController.text = provider.serviceTitle;
    if (provider.bookingMode == "add" || provider.serviceTitle.toLowerCase().contains("sign")) {
      needSignInstalled = true;
    }

    _fetchBlockedDates();
    _checkAvailability(selectedDate);
  }

  void _fetchBlockedDates() {
    final provider = context.read<AppProvider>();
    if (provider.freelancerId.isEmpty) return;

    _availabilityService.getBlockedDates(provider.freelancerId).listen((dates) {
      if (mounted) {
        setState(() {
          _blockedDates = dates;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Schedule", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Choose a date and time you want your service",
                style: TextStyle(
                  color: ReallyColors.semiTransparent2,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Date",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    TableCalendar(
                      firstDay: DateTime.utc(2020),
                      lastDay: DateTime.utc(2030),
                      focusedDay: selectedDate,
                      selectedDayPredicate: (day) =>
                          isSameDay(selectedDate, day),
                      onDaySelected: (selected, focused) {
                        setState(() {
                          selectedDate = selected;
                        });
                        _checkAvailability(selected);
                      },
                      headerStyle: const HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                      ),
                      calendarBuilders: CalendarBuilders(
                        defaultBuilder: (context, day, focusedDay) {
                          final dayStr =
                              _availabilityService.normalizeDay(day);
                          if (_blockedDates.contains(dayStr)) {
                            return Container(
                              margin: const EdgeInsets.all(4.0),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${day.day}',
                                style: const TextStyle(color: Colors.red),
                              ),
                            );
                          }
                          return null;
                        },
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
                    const SizedBox(height: 50),
                    const Text("Time",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        )),
                    const SizedBox(height: 5),
                    context.read<AppProvider>().bookingMode == "sign" || needSignInstalled
                        ? Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => selectedTime = const TimeOfDay(hour: 9, minute: 0)),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    decoration: BoxDecoration(
                                      color: selectedTime != null && selectedTime!.hour < 12 ? ReallyColors.deepBlue : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: ReallyColors.deepBlue),
                                    ),
                                    child: Center(
                                      child: Text(
                                        "AM",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: selectedTime != null && selectedTime!.hour < 12 ? Colors.white : ReallyColors.deepBlue,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => selectedTime = const TimeOfDay(hour: 14, minute: 0)),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    decoration: BoxDecoration(
                                      color: selectedTime != null && selectedTime!.hour >= 12 ? ReallyColors.deepBlue : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: ReallyColors.deepBlue),
                                    ),
                                    child: Center(
                                      child: Text(
                                        "PM",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: selectedTime != null && selectedTime!.hour >= 12 ? Colors.white : ReallyColors.deepBlue,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : GestureDetector(
                            onTap: _pickTime,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                              decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: ReallyColors.softBlueGrey,
                                    width: 0.5,
                                  )),
                              child: Text(
                                selectedTime?.format(context) ?? 'Select Time',
                                style: TextStyle(
                                    fontSize: 16,
                                    color: selectedTime == null
                                        ? Colors.grey
                                        : Theme.of(context).colorScheme.onSurface),
                              ),
                            ),
                          ),
                    const SizedBox(height: 15),
                    if (!_isAvailable && !_isCheckingAvailability)
                      const Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red, size: 16),
                          SizedBox(width: 8),
                          Text(
                            "Ally is not available on this date.",
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ],
                      ),
                    if (_isCheckingAvailability)
                      const Row(
                        children: [
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Checking availability...",
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    const SizedBox(height: 30),
                    if (context.read<AppProvider>().bookingMode == "sign" || needSignInstalled) ...[
                      AddressAutocompleteField(
                        label: "Sign Pickup Address",
                        hintText: "Where should the Wrangler pick up the sign?",
                        controller: pickupAddressController,
                      ),
                      const SizedBox(height: 20),
                      AddressAutocompleteField(
                        label: "Sign Drop-off/Install Address",
                        hintText: "Where is the property?",
                        controller: addressController,
                      ),
                    ] else ...[
                      AddressAutocompleteField(
                        label: "Address",
                        hintText: "Input your address",
                        controller: addressController,
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Do you need a sign installed?",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: ReallyColors.semiTransparent2,
                          ),
                        ),
                        Switch(
                          activeThumbColor: ReallyColors.deepBlue,
                          value: needSignInstalled,
                          onChanged: (value) {
                            setState(() {
                              needSignInstalled = value;
                              if (!value) differentSignDate = false;
                            });
                          },
                        ),
                      ],
                    ),
                    if (needSignInstalled && context.read<AppProvider>().bookingMode != "sign") ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Different date for sign install?",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: ReallyColors.semiTransparent2,
                            ),
                          ),
                          Switch(
                            activeThumbColor: ReallyColors.deepBlue,
                            value: differentSignDate,
                            onChanged: (value) {
                              setState(() {
                                differentSignDate = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                    if (differentSignDate) ...[
                      const SizedBox(height: 20),
                      const Text("Sign Install Date",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      TableCalendar(
                        firstDay: DateTime.utc(2020),
                        lastDay: DateTime.utc(2030),
                        focusedDay: signInstallDate,
                        selectedDayPredicate: (day) =>
                            isSameDay(signInstallDate, day),
                        onDaySelected: (selected, focused) {
                          setState(() {
                            signInstallDate = selected;
                          });
                        },
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                        ),
                        calendarBuilders: CalendarBuilders(
                          defaultBuilder: (context, day, focusedDay) {
                            for (final dateStr in _blockedDates) {
                              try {
                                final d = DateTime.parse(dateStr);
                                if (day.day == d.day &&
                                    day.month == d.month &&
                                    day.year == d.year) {
                                  return Center(
                                    child: Text(
                                      '${day.day}',
                                      style: const TextStyle(
                                          color: ReallyColors.primaryOrange,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  );
                                }
                              } catch (_) {}
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text("Sign Install Time",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: _pickSignTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 15, horizontal: 20),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                signInstallTime?.format(context) ?? 'Select Time',
                                style: TextStyle(
                                    fontSize: 16,
                                    color: signInstallTime == null
                                        ? Colors.grey
                                        : Theme.of(context).colorScheme.onSurface),
                              ),
                              const Icon(Icons.access_time, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    InputField2(
                      label: "Title",
                      hintText: "Input your title",
                      controller: titleController,
                    ),
                    const SizedBox(height: 30),
                    InputField2(
                      label: "Instruction/Description",
                      controller: instructionsController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
              // Continue Button
              ActionButton(
                title: _isCheckingAvailability ? "Checking..." : "Continue",
                onPressed: (_isAvailable && !_isCheckingAvailability && selectedTime != null && (!differentSignDate || signInstallTime != null))
                    ? () {
                        final prov = context.read<AppProvider>();
                        prov.serviceDate = selectedDate;
                        prov.serviceTime = selectedTime;
                        prov.serviceAddress = addressController.text;
                        prov.pickupAddress = pickupAddressController.text;
                        prov.serviceTitle = titleController.text;
                        prov.serviceDescription = instructionsController.text;
                        prov.needsSignService = needSignInstalled;
                        
                        if (differentSignDate) {
                          prov.signInstallDate = signInstallDate;
                          prov.signInstallTime = signInstallTime;
                        } else {
                          prov.signInstallDate = null;
                          prov.signInstallTime = null;
                        }

                        // Ensure sign-only flow has Wrangler freelancerType and proper pricing
                        if (prov.bookingMode == "add" || prov.bookingMode == "remove" || prov.bookingMode == "sign") {
                          prov.servicePrice = PricingCalculator.signServiceCharge;
                          prov.freelancerType = "signWrangler";
                        }

                        openNewScreen(context, const PaymentSummaryScreen());
                      }
                    : null,
              )
            ],
          ),
        ),
      ),
    );
  }
}
