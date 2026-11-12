import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/screens/broker/others/home/schedule_service.dart';
import 'package:really/components/primary/profile_image.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/really_colors.dart';
import 'package:really/utils/availability_service.dart';
import 'package:really/utils/pricing_calculator.dart';

class SelectAllyScreen extends StatefulWidget {
  final String freelancerType;

  const SelectAllyScreen({required this.freelancerType, super.key});

  @override
  State<SelectAllyScreen> createState() => _SelectAllyScreenState();
}

class _SelectAllyScreenState extends State<SelectAllyScreen> {
  FirebaseFirestore firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> allys = [];
  Set<String> savedAllyIds = {};
  final AvailabilityService _availabilityService = AvailabilityService();
  Map<String, bool> _availabilityMap = {};
  bool _isCheckingAvailability = false;
  DateTime? _selectedFilterDate;

  // Search functionality
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchAlly();
  }

  Future<void> _updateDateFilter(DateTime? date) async {
    if (date == null) return;
    setState(() {
      _selectedFilterDate = date;
      _isCheckingAvailability = true;
    });
    final List<String> uids = allys.map((a) => a['id'] as String).toList();
    final availabilities =
        await _availabilityService.getBatchAvailability(uids, date);
    if (mounted) {
      setState(() {
        _availabilityMap = availabilities;
        _isCheckingAvailability = false;
      });
    }
  }

  void fetchAlly() async {
    EasyLoading.show();
    try {
      final user = FirebaseAuth.instance.currentUser;

      // 1. Fetch Saved Allies
      if (user != null) {
        final savedQuery = await firestore
            .collection("users")
            .doc(user.uid)
            .collection("saved_allies")
            .get();
        savedAllyIds = savedQuery.docs.map((e) => e.id).toSet();
      }

      // 2. Fetch All Allies of Type
      final query = await firestore
          .collection("users")
          .where("userType", isEqualTo: widget.freelancerType)
          .get();

      List<Map<String, dynamic>> loadedAllys = [];
      for (var element in query.docs) {
        if (element.id == user?.uid) continue; // Don't show self

        var parsedUserInfo = element.data();

        // Approval Gate: Only show approved and non-suspended allies to brokers
        final bool isApproved = parsedUserInfo["isApproved"] == true;
        final String status = parsedUserInfo["status"] ?? "Active";
        if (!isApproved || status == "Suspended") continue;

        bool isSaved = savedAllyIds.contains(element.id);

        loadedAllys.add(
          {
            "id": element.id,
            "name": parsedUserInfo["fullName"] ?? "Unknown",
            "status": parsedUserInfo["status"] ?? "Active",
            "price": parsedUserInfo["servicePrice"] ?? 0,
            "image": parsedUserInfo["photoURL"] ??
                parsedUserInfo["profileImage"] ??
                "",
            "about": parsedUserInfo["about"] ?? "",
            "about_lower":
                (parsedUserInfo["about"] ?? "").toString().toLowerCase(),
            "packages": parsedUserInfo["packages"] ?? [], // Dynamic packages
            "serviceTags":
                parsedUserInfo["serviceTags"] ?? [], // For search filtering
            "customCategories": parsedUserInfo["customCategories"] ??
                [], // For search filtering
            "serviceAddress": parsedUserInfo["serviceAddress"] ?? "",
            "zipCode": parsedUserInfo["zipCode"] ?? "",
            "city": parsedUserInfo["city"] ?? "",
            "state": parsedUserInfo["state"] ?? "",
            "isSaved": isSaved,
            "createdAt": parsedUserInfo["createdAt"],
          },
        );
      }

      // Sort: Saved Allies First
      loadedAllys.sort((a, b) {
        if (a['isSaved'] && !b['isSaved']) return -1;
        if (!a['isSaved'] && b['isSaved']) return 1;
        return 0;
      });

      // Batch fetch availability for the list
      setState(() => _isCheckingAvailability = true);
      final List<String> uids =
          loadedAllys.map((a) => a['id'] as String).toList();
      final targetDate = _selectedFilterDate ?? DateTime.now();
      final availabilities =
          await _availabilityService.getBatchAvailability(uids, targetDate);

      if (mounted) {
        setState(() {
          allys = loadedAllys;
          _availabilityMap = availabilities;
          _selectedFilterDate = targetDate;
          _isCheckingAvailability = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingAvailability = false;
        });
      }
      EasyLoading.showError("Failed to fetch allies: $e");
    } finally {
      EasyLoading.dismiss();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Select Ally",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Choose a partner for your job. Saved allies are outlined in orange.",
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Search Bar & Date Filter
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search by name or service...",
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value.toLowerCase();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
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
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _selectedFilterDate != null
                          ? ReallyColors.deepBlue
                          : Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _selectedFilterDate != null
                              ? ReallyColors.deepBlue
                              : Colors.transparent),
                    ),
                    child: Icon(
                      Icons.calendar_month,
                      color: _selectedFilterDate != null
                          ? Colors.white
                          : Colors.grey,
                    ),
                  ),
                ),
                if (_selectedFilterDate != null) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      setState(() => _selectedFilterDate = null);
                      _updateDateFilter(DateTime.now());
                      setState(() => _selectedFilterDate = null);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          const Icon(Icons.close, color: Colors.red, size: 24),
                    ),
                  ),
                ],
              ],
            ),
            if (_selectedFilterDate != null) ...[
              const SizedBox(height: 10),
              Text(
                "Showing availability for: ${_selectedFilterDate!.month}/${_selectedFilterDate!.day}/${_selectedFilterDate!.year}",
                style: const TextStyle(
                    fontSize: 12,
                    color: ReallyColors.deepBlue,
                    fontWeight: FontWeight.bold),
              ),
            ],
            const SizedBox(height: 20),

            Flexible(
              child: Builder(
                builder: (context) {
                  if (_isCheckingAvailability) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Apply filter
                  final filteredAllys = allys.where((ally) {
                    // Availability check
                    final isAvail = _availabilityMap[ally['id']] ?? true;
                    if (!isAvail) return false;

                    final searchTrimmed = _searchQuery.trim();
                    if (searchTrimmed.isEmpty) return true;

                    // Search query check - name
                    final nameMatch = ally['name']
                        .toString()
                        .toLowerCase()
                        .contains(searchTrimmed);

                    // Search packages safely (handle both Map and String)
                    final serviceMatch =
                        (ally['packages'] as List?)?.any((pkg) {
                              if (pkg is Map) {
                                final catMatch = pkg['category']
                                        ?.toString()
                                        .toLowerCase()
                                        .contains(searchTrimmed) ??
                                    false;
                                final titleMatch = pkg['title']
                                        ?.toString()
                                        .toLowerCase()
                                        .contains(searchTrimmed) ??
                                    false;
                                final nameMatch = pkg['name']
                                        ?.toString()
                                        .toLowerCase()
                                        .contains(searchTrimmed) ??
                                    false;
                                final descMatch = pkg['description']
                                        ?.toString()
                                        .toLowerCase()
                                        .contains(searchTrimmed) ??
                                    false;
                                return catMatch ||
                                    titleMatch ||
                                    nameMatch ||
                                    descMatch;
                              }
                              return pkg
                                  .toString()
                                  .toLowerCase()
                                  .contains(searchTrimmed);
                            }) ??
                            false;

                    // Search service tags
                    final tagsMatch = (ally['serviceTags'] as List?)?.any(
                            (tag) => tag
                                .toString()
                                .toLowerCase()
                                .contains(searchTrimmed)) ??
                        false;

                    // Search custom categories
                    final customMatch = (ally['customCategories'] as List?)
                            ?.any((cat) => cat
                                .toString()
                                .toLowerCase()
                                .contains(searchTrimmed)) ??
                        false;

                    // Search about/bio text
                    final aboutMatch =
                        ally['about_lower'].toString().contains(searchTrimmed);

                    // Search location (Address, Zip, City, State)
                    final addrMatch = ally['serviceAddress']
                        .toString()
                        .toLowerCase()
                        .contains(searchTrimmed);
                    final zipMatch = ally['zipCode']
                        .toString()
                        .toLowerCase()
                        .contains(searchTrimmed);
                    final cityMatch = ally['city']
                        .toString()
                        .toLowerCase()
                        .contains(searchTrimmed);
                    final stateMatch = ally['state']
                        .toString()
                        .toLowerCase()
                        .contains(searchTrimmed);
                    final locationMatch =
                        addrMatch || zipMatch || cityMatch || stateMatch;

                    return nameMatch ||
                        serviceMatch ||
                        tagsMatch ||
                        customMatch ||
                        aboutMatch ||
                        locationMatch;
                  }).toList();

                  // Sort saved allies to top automatically
                  if (_searchQuery.isEmpty) {
                    filteredAllys.sort((a, b) {
                      bool aSaved = (a['isSaved'] as bool?) ?? false;
                      bool bSaved = (b['isSaved'] as bool?) ?? false;
                      if (aSaved && !bSaved) return -1;
                      if (!aSaved && bSaved) return 1;
                      return 0;
                    });
                  }

                  if (filteredAllys.isEmpty && allys.isNotEmpty) {
                    return const Center(
                        child: Text("No allies found matching your search."));
                  }

                  return ListView.separated(
                    itemCount: filteredAllys.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 20),
                    itemBuilder: (context, index) {
                      final ally = filteredAllys[index];
                      final bool isSaved = ally['isSaved'] as bool;
                      final double price = toDouble(ally['price']);

                      return Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: isSaved
                              ? Border.all(
                                  color: ReallyColors.deepBlue, width: 1.5)
                              : null,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // TAP LEFT TO SCHEDULE
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  if (ally["packages"] != null &&
                                      (ally["packages"] as List).isNotEmpty) {
                                    _showPackagePicker(context, ally);
                                  } else {
                                    context.read<AppProvider>().freelancerType =
                                        widget.freelancerType;
                                    context.read<AppProvider>().freelancerId =
                                        ally["id"];
                                    context.read<AppProvider>().servicePrice =
                                        price;
                                    context.read<AppProvider>().isMyAlly =
                                        isSaved;

                                    openNewScreen(
                                        context, const ScheduleServiceScreen());
                                  }
                                },
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProfileImage(
                                      photoURL: ally["image"],
                                      size: 30, // 30 radius = 60 size
                                    ),
                                    const SizedBox(width: 15),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  ally["name"]!,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Builder(
                                                builder: (context) {
                                                  final bool isAvailable =
                                                      _availabilityMap[
                                                              ally["id"]] ??
                                                          true;
                                                  return Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: isAvailable
                                                          ? Colors.green
                                                              .withValues(
                                                                  alpha: 0.1)
                                                          : Colors.red
                                                              .withValues(
                                                                  alpha: 0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                    ),
                                                    child: Text(
                                                      _isCheckingAvailability
                                                          ? "Checking..."
                                                          : (isAvailable
                                                              ? "Available"
                                                              : "Busy Today"),
                                                      style: TextStyle(
                                                        color: isAvailable
                                                            ? Colors.green
                                                            : Colors.red,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                              if (isSaved)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                                  margin: const EdgeInsets.only(
                                                      left: 4),
                                                  decoration: BoxDecoration(
                                                    color: ReallyColors.deepBlue
                                                        .withValues(alpha: 0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: const Text("My Ally",
                                                      style: TextStyle(
                                                          color: ReallyColors
                                                              .deepBlue,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.bold)),
                                                )
                                            ],
                                          ),
                                          Builder(builder: (context) {
                                            String activeSince = "Unknown";
                                            if (ally["createdAt"] != null &&
                                                ally["createdAt"]
                                                    is Timestamp) {
                                              final dt = (ally["createdAt"]
                                                      as Timestamp)
                                                  .toDate();
                                              final monthNames = [
                                                "Jan",
                                                "Feb",
                                                "Mar",
                                                "Apr",
                                                "May",
                                                "Jun",
                                                "Jul",
                                                "Aug",
                                                "Sep",
                                                "Oct",
                                                "Nov",
                                                "Dec"
                                              ];
                                              activeSince =
                                                  "${monthNames[dt.month - 1]} ${dt.year}";
                                            }
                                            return Text(
                                              "Active since $activeSince",
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 13),
                                            );
                                          }),
                                          const SizedBox(height: 4),
                                          Text(
                                            ally["about"],
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              children: [
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSaved
                                        ? Colors.white
                                        : ReallyColors.deepBlue,
                                    foregroundColor: isSaved
                                        ? ReallyColors.deepBlue
                                        : Colors.white,
                                    side: isSaved
                                        ? const BorderSide(
                                            color: ReallyColors.deepBlue)
                                        : null,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 0),
                                    minimumSize: const Size(60, 30),
                                  ),
                                  onPressed: () {
                                    openNewScreen(
                                        context,
                                        ProfilePreviewScreen(
                                            freelancerId: ally["id"]));
                                  },
                                  child: const Text("View",
                                      style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            )
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPackagePicker(BuildContext context, Map<String, dynamic> ally) {
    Set<int> selectedIndices = {};

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final List<dynamic> packages = ally['packages'] ?? [];
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            double totalServicePrice = 0;
            bool anyNeedsSignFee = false;

            for (int i in selectedIndices) {
              final pkg = packages[i] as Map<String, dynamic>;
              final double pkgPrice = toDouble(pkg['price']);
              totalServicePrice += pkgPrice;
              if (PricingCalculator.requiresSignFee(
                  pkg['category'] as String? ?? '')) {
                anyNeedsSignFee = true;
              }
            }

            // Broker total: service price (sign fee is already baked into the package price by the freelancer)
            final double brokerTotal = totalServicePrice;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Select packages from ${ally['name']}",
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Select one or more services for this job.",
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: packages.length,
                        itemBuilder: (context, index) {
                          final package =
                              packages[index] as Map<String, dynamic>;
                          final String packageName = (package['name'] ??
                                  package['title'] ??
                                  package['category'] ??
                                  'Package')
                              .toString();
                          final String category =
                              (package['category'] ?? '').toString();
                          final String description =
                              (package['description'] ?? '').toString();
                          final double pkgPrice = toDouble(package['price']);

                          final double displayPrice = pkgPrice;
                          final bool isSelected =
                              selectedIndices.contains(index);

                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              packageName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (category.isNotEmpty &&
                                    category != packageName)
                                  Text(
                                    category,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                if (description.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: 2, bottom: 2),
                                    child: Text(
                                      description,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                Text(
                                  '\$${displayPrice.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: ReallyColors.primaryOrange,
                                  ),
                                ),
                              ],
                            ),
                            value: isSelected,
                            activeColor: ReallyColors.primaryOrange,
                            onChanged: (bool? value) {
                              setModalState(() {
                                if (value == true) {
                                  selectedIndices.add(index);
                                } else {
                                  selectedIndices.remove(index);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: \$${brokerTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedIndices.isEmpty
                                ? Colors.grey
                                : ReallyColors.primaryOrange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: selectedIndices.isEmpty
                              ? null
                              : () {
                                  List<String> selectedTitles = [];
                                  for (int i in selectedIndices) {
                                    final pkg =
                                        packages[i] as Map<String, dynamic>;
                                    final String title = (pkg['name'] ??
                                            pkg['title'] ??
                                            pkg['category'] ??
                                            "Unknown")
                                        .toString();
                                    selectedTitles.add(title);
                                  }

                                  context.read<AppProvider>().freelancerType =
                                      widget.freelancerType;
                                  context.read<AppProvider>().freelancerId =
                                      ally["id"];
                                  // Store broker-facing total (service + sign fee)
                                  context.read<AppProvider>().servicePrice =
                                      brokerTotal;
                                  context.read<AppProvider>().serviceTitle =
                                      selectedTitles.join(" + ");
                                  context.read<AppProvider>().isMyAlly =
                                      ally['isSaved'];
                                  // Signal sign service is included
                                  context.read<AppProvider>().needsSignService =
                                      anyNeedsSignFee;

                                  Navigator.pop(context); // close bottom sheet
                                  // After scheduling completes, land on Tom's profile
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ScheduleServiceScreen(),
                                    ),
                                  ).then((_) {
                                    if (context.mounted) {
                                      openNewScreen(
                                        context,
                                        ProfilePreviewScreen(
                                          freelancerId: ally["id"],
                                          freelancerData: ally,
                                        ),
                                      );
                                    }
                                  });
                                },
                          child: const Text("Continue"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
