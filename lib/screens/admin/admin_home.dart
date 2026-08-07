import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:really/components/primary/function_button.dart';
import 'package:really/screens/admin/bookings.dart';
import 'package:really/screens/admin/fee_settings.dart';
import 'package:really/screens/admin/jobs_list.dart';
import 'package:really/screens/admin/revenue.dart';
import 'package:really/screens/admin/user_activities.dart';
import 'package:really/screens/admin/user_management.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/pricing_calculator.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome 👋",
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.read<AppProvider>().userName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => showSignOutDialog(context),
                    child: CircleAvatar(
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      radius: 20,
                      child: Icon(
                        Icons.logout,
                        size: 20,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              StreamBuilder<List<QuerySnapshot>>(
                stream: Rx.combineLatest3<QuerySnapshot, QuerySnapshot, QuerySnapshot, List<QuerySnapshot>>(
                  FirebaseFirestore.instance.collection('bookings').where('status', isEqualTo: 'Completed').snapshots(),
                  FirebaseFirestore.instance.collection('signJobs').where('status', isEqualTo: 'completed').snapshots(),
                  FirebaseFirestore.instance.collection('users').snapshots(),
                  (b, s, u) => [b, s, u],
                ),
                builder: (context, snapshot) {
                  int jobCount = 0;
                  int userCount = 0;
                  double totalRevenue = 0;
                  double platformEarnings = 0;

                  if (snapshot.hasData) {
                    final bookingDocs = snapshot.data![0].docs;
                    final signJobDocs = snapshot.data![1].docs;
                    final userDocs = snapshot.data![2].docs;

                    // Only count completed jobs in the totals
                    jobCount = bookingDocs.length + signJobDocs.length;
                    userCount = userDocs.length;

                    // Tally regular bookings
                    for (var doc in bookingDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final price = toDouble(data['servicePrice']);
                      final isMyAlly = data['isMyAlly'] ?? false;
                      totalRevenue += price;
                      platformEarnings += PricingCalculator.calculatePlatformFee(price, isMyAlly);
                    }

                    // Tally sign jobs
                    for (var doc in signJobDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final charge = toDouble(data['charge']);
                      final wranglerPayout = toDouble(data['wranglerPayout']);
                      totalRevenue += charge;
                      platformEarnings += (charge - wranglerPayout);
                    }
                  }

                  return Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStatBox("Jobs", jobCount.toString(), () {
                            openNewScreen(context, const JobsListScreen());
                          }),
                          _buildStatBox("Users", userCount.toString()),
                          _buildStatBox("Total Volume", "\$${totalRevenue.toStringAsFixed(2)}"),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Platform Earnings",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            Text(
                              "\$${platformEarnings.toStringAsFixed(2)}",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),
              
              // 🧪 Milestone 12: Network Health & Ratios
              const Text(
                "Network Health (Openings)",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection("system").doc("stats").snapshots(),
                builder: (context, snapshot) {
                  int brokers = 0;
                  int allies = 0;
                  int wranglers = 0;

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    brokers = data['brokerCount'] ?? 0;
                    allies = data['allyCount'] ?? 0;
                    wranglers = data['wranglerCount'] ?? 0;
                  }
                  
                  final data = (snapshot.hasData && snapshot.data!.exists) ? snapshot.data!.data() as Map<String, dynamic> : {};
                  bool forceOpenAllies = data['forceOpenAllies'] == true;
                  bool forceLockAllies = data['forceLockAllies'] == true;
                  bool forceOpenWranglers = data['forceOpenWranglers'] == true;
                  bool forceLockWranglers = data['forceLockWranglers'] == true;

                  int maxAllies = (brokers / 5).floor();
                  if (brokers > 0 && maxAllies == 0) maxAllies = 1;
                  int maxWranglers = (brokers / 7).floor();
                  if (brokers > 0 && maxWranglers == 0) maxWranglers = 1;

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        _buildRatioIndicator(
                          "Ally Ratio (1:5)", 
                          allies, 
                          maxAllies, 
                          Theme.of(context).colorScheme.primary
                        ),
                        Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          spacing: 10,
                          children: [
                            _buildOverrideToggle("Force Open", forceOpenAllies, (val) => _setOverride('forceOpenAllies', val, 'forceLockAllies')),
                            _buildOverrideToggle("Force Lock", forceLockAllies, (val) => _setOverride('forceLockAllies', val, 'forceOpenAllies')),
                          ],
                        ),
                        const Divider(height: 30),
                        _buildRatioIndicator(
                          "Wrangler Ratio (1:7)", 
                          wranglers, 
                          maxWranglers, 
                          Colors.orange
                        ),
                        Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          spacing: 10,
                          children: [
                            _buildOverrideToggle("Force Open", forceOpenWranglers, (val) => _setOverride('forceOpenWranglers', val, 'forceLockWranglers')),
                            _buildOverrideToggle("Force Lock", forceLockWranglers, (val) => _setOverride('forceLockWranglers', val, 'forceOpenWranglers')),
                          ],
                        ),
                        const SizedBox(height: 20),
                        TextButton.icon(
                          onPressed: _syncStats,
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text("Sync Network Stats", style: TextStyle(fontSize: 12)),
                        )
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),

              Text(
                "Dashboard",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              FunctionButton(
                label: "User Management",
                onPressed: () {
                  openNewScreen(context, const UserManagementScreen());
                },
              ),
              FunctionButton(
                label: "User Activity Logs",
                onPressed: () {
                  openNewScreen(context, UserActivitiesScreen());
                },
              ),
              FunctionButton(
                label: "Bookings",
                onPressed: () {
                  openNewScreen(context, BookingsScreen());
                },
              ),
              FunctionButton(
                label: "Revenue",
                onPressed: () {
                  openNewScreen(context, RevenueScreen());
                },
              ),
              FunctionButton(
                label: "Fee Configuration",
                onPressed: () {
                  openNewScreen(context, const FeeSettingsScreen());
                },
              ),
              FunctionButton(
                label: "1099 Tax Reporting",
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            "1099 Tax Reports will be generated at the end of the fiscal year.")),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatioIndicator(String label, int current, int max, Color color) {
    // When there are no brokers yet, max is 0 — show a neutral "no data" state
    if (max == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text("Open", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.0,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4.0),
            child: Text("Accepting signups — tap Sync to update counts", style: TextStyle(fontSize: 10, color: Colors.grey)),
          ),
        ],
      );
    }

    final clamped = current.clamp(0, max + 10);
    double progress = (clamped / max).clamp(0.0, 1.0);
    bool isAtCapacity = current >= max;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text("$current / $max", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isAtCapacity ? Colors.red : Colors.green)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: color.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(isAtCapacity ? Colors.red : color),
          ),
        ),
        if (isAtCapacity)
          const Padding(
            padding: EdgeInsets.only(top: 4.0),
            child: Text("At Capacity - Signups Blocked", style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }


  void _syncStats() async {
    EasyLoading.show(status: "Auditing network...");
    try {
      final results = await FirebaseFunctions.instance.httpsCallable('syncUserStats').call();
      final counts = results.data['counts'];
      
      EasyLoading.showSuccess("Audit Complete");
      
      if (mounted) {
        showDialog(
          context: context, 
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 10),
                Text("Stats Synchronized"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("The following population counts were successfully recalibrated:", style: TextStyle(fontSize: 12)),
                const SizedBox(height: 15),
                _buildSyncResultRow("Brokers (Supply)", counts['brokers'] ?? 0),
                _buildSyncResultRow("Allies (Demand)", counts['allies'] ?? 0),
                _buildSyncResultRow("Sign Wranglers", counts['wranglers'] ?? 0),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))
            ],
          )
        );
      }
    } catch (e) {
      EasyLoading.showError("Failed to sync stats: $e");
    }
  }

  Widget _buildOverrideToggle(String title, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: const TextStyle(fontSize: 11)),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: title == "Force Lock" ? Colors.red : Colors.green,
        ),
      ],
    );
  }

  void _setOverride(String fieldToSet, bool value, String fieldToClear) async {
    try {
      Map<String, dynamic> update = {fieldToSet: value};
      if (value == true) {
        update[fieldToClear] = false; // Mutually exclusive
      }
      await FirebaseFirestore.instance.collection("system").doc("stats").set(update, SetOptions(merge: true));
    } catch (e) {
      EasyLoading.showError("Failed to update override");
    }
  }

  Widget _buildSyncResultRow(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(count.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatBox(String label, String value, [VoidCallback? onTap]) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 110,
          width: MediaQuery.of(context).size.width / 3,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(10),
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
                color: Theme.of(context).shadowColor.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
