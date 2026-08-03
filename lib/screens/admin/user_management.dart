import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/screens/broker/others/home/profile_preview.dart';
import 'package:really/utils/functions.dart';
import 'package:really/utils/app_provider.dart';
import 'package:provider/provider.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['All', 'Brokers', 'Allies', 'Wranglers', 'Ad Reps', 'Applicants'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("User Management", style: TextStyle(fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const _UserListTab(roleFilter: null),
          const _UserListTab(roleFilter: 'broker'),
          const _UserListTab(roleFilter: 'ally'),
          const _UserListTab(roleFilter: 'signWrangler'),
          const _UserListTab(roleFilter: 'adSalesRep'),
          const _ApplicantListTab(),
        ],
      ),
    );
  }
}

class _UserListTab extends StatelessWidget {
  final String? roleFilter;
  const _UserListTab({this.roleFilter});

  @override
  Widget build(BuildContext context) {
    Query query = FirebaseFirestore.instance.collection('users');
    if (roleFilter != null) {
      query = query.where('userType', isEqualTo: roleFilter);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text("No users found.", style: TextStyle(color: Colors.grey)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final uid = docs[index].id;
            return _UserCard(uid: uid, data: data);
          },
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> data;

  const _UserCard({required this.uid, required this.data});

  String _roleLabel(String? role) {
    switch (role) {
      case 'broker': return 'Broker';
      case 'ally': return 'Ally';
      case 'signWrangler': return 'Sign Wrangler';
      case 'adSalesRep': return 'Ad Sales Rep';
      default: return role ?? 'Unknown';
    }
  }

  Color _roleColor(String? role, BuildContext context) {
    switch (role) {
      case 'broker': return Colors.blue;
      case 'ally': return Colors.green;
      case 'signWrangler': return Colors.orange;
      case 'adSalesRep': return Colors.purple;
      default: return Theme.of(context).colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String role = data['userType'] ?? '';
    final String name = data['fullName'] ?? data['brokerageName'] ?? 'Unnamed User';
    final String email = data['email'] ?? '';
    final double? customFee = (data['customFeePercentage'] as num?)?.toDouble();

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('bookings')
          .where(role == 'broker' ? 'agentId' : 'freelancerId', isEqualTo: uid)
          .get(),
      builder: (context, bookingSnap) {
        final totalJobs = bookingSnap.data?.docs.length ?? 0;
        final completedJobs = bookingSnap.data?.docs
                .where((d) => (d.data() as Map)['status'] == 'Completed')
                .length ??
            0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07),
            ),
          ),
          child: role == 'signWrangler'
              ? _buildWranglerExpansionTile(context, name, email, totalJobs, completedJobs, customFee)
              : ListTile(
                  onTap: () {
                    if (role == 'ally') {
                      context.read<AppProvider>().freelancerId = uid;
                      context.read<AppProvider>().freelancerType = role;
                      openNewScreen(context, ProfilePreviewScreen(freelancerId: uid));
                    } else if (role == 'broker') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Brokers do not have a public profile.")),
                      );
                    }
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: _roleColor(role, context).withValues(alpha: 0.12),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _roleColor(role, context),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _roleColor(role, context).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _roleLabel(role),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _roleColor(role, context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(email, style: TextStyle(fontSize: 12, color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _buildJobChip(context, "Jobs: $totalJobs", Colors.blue),
                          _buildJobChip(context, "Completed: $completedJobs", Colors.green),
                          if (customFee != null) ...[
                            _buildJobChip(context, "Custom: ${(customFee * 100).toStringAsFixed(0)}%", Colors.orange),
                          ],
                          // Show approval status badge for Allies & Wranglers
                          if (role == 'ally' || role == 'signWrangler') ...[
                            _buildJobChip(
                              context,
                              (data['isApproved'] == true) ? "✓ Approved" : "⏳ Pending Approval",
                              (data['isApproved'] == true) ? Colors.green : Colors.orange,
                            ),
                          ],
                        ],
                      ),
                      // Approve / Suspend row for Allies
                      if (role == 'ally') ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (data['isApproved'] != true)
                              ElevatedButton.icon(
                                onPressed: () => _setApproval(context, uid, true),
                                icon: const Icon(Icons.check_circle_outline, size: 14),
                                label: const Text("Approve", style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              )
                            else
                              OutlinedButton.icon(
                                onPressed: () => _setApproval(context, uid, false),
                                icon: const Icon(Icons.block, size: 14, color: Colors.red),
                                label: const Text("Suspend", style: TextStyle(fontSize: 12, color: Colors.red)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.red),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  trailing: (role == 'ally')
                      ? IconButton(
                          icon: const Icon(Icons.tune, size: 20),
                          tooltip: "Adjust Fee Split",
                          onPressed: () => _showFeeEditDialog(context, uid, name, customFee, role),
                        )
                      : null,
                ),
        );
      },
    );
  }

  Widget _buildWranglerExpansionTile(BuildContext context, String name, String email,
      int totalJobs, int completedJobs, double? customFee) {
    final String licenseUrl = data['driversLicenseURL'] ?? data['driversLicense'] ?? '';
    final String vehicleType = data['vehicleType'] ?? '';
    final String phone = data['phone'] ?? 'No phone';

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.withValues(alpha: 0.12),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15), overflow: TextOverflow.ellipsis),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
              child: const Text('Sign Wrangler', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange)),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(email, style: TextStyle(fontSize: 12, color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _buildJobChip(context, "Jobs: $totalJobs", Colors.blue),
                _buildJobChip(context, "Completed: $completedJobs", Colors.green),
                if (licenseUrl.isNotEmpty)
                  _buildJobChip(context, "✓ License on file", Colors.teal),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.tune, size: 20),
          tooltip: "Adjust Payout",
          onPressed: () => _showFeeEditDialog(context, uid, name, customFee, 'signWrangler'),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (phone.isNotEmpty) ...[
            const Divider(height: 1),
            const SizedBox(height: 12),
            _adminInfoRow("Phone", phone),
          ],
          if (vehicleType.isNotEmpty)
            _adminInfoRow("Vehicle", vehicleType),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text("Driver's License", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          const SizedBox(height: 8),
          if (licenseUrl.isNotEmpty)
            GestureDetector(
              onTap: () => _showFullLicense(context, licenseUrl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  licenseUrl,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Text("Could not load image", style: TextStyle(color: Colors.red)),
                ),
              ),
            )
          else
            const Text("No driver's license on file.", style: TextStyle(color: Colors.red, fontSize: 13)),
          const SizedBox(height: 16),
          // Approve / Suspend for Wranglers
          Row(
            children: [
              if (data['isApproved'] != true)
                ElevatedButton.icon(
                  onPressed: () => _setApproval(context, uid, true),
                  icon: const Icon(Icons.check_circle_outline, size: 14),
                  label: const Text("Approve Access", style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => _setApproval(context, uid, false),
                  icon: const Icon(Icons.block, size: 14, color: Colors.red),
                  label: const Text("Suspend Access", style: TextStyle(fontSize: 12, color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showFullLicense(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _adminInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 70, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildJobChip(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Future<void> _setApproval(BuildContext context, String uid, bool approve) async {
    EasyLoading.show(status: approve ? 'Approving...' : 'Suspending...');
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isApproved': approve,
        'approvedAt': approve ? FieldValue.serverTimestamp() : null,
      });
      EasyLoading.showSuccess(approve ? 'Account approved!' : 'Account suspended.');
    } catch (e) {
      EasyLoading.showError('Failed: $e');
    }
  }

  void _showFeeEditDialog(
      BuildContext context, String uid, String name, double? currentFee, String role) {
    final bool isWrangler = role == 'signWrangler';
    final controller = TextEditingController(
      text: currentFee != null ? (currentFee * 100).toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Adjust Split for $name"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isWrangler
                  ? "Set a custom install payout override for this Wrangler (in \$). Leave empty to use global rate."
                  : "Set a custom platform fee percentage for this Ally (e.g. 5 for 5%). Leave empty to use global rate.",
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                hintText: isWrangler ? "e.g. 25.00" : "e.g. 5",
                suffixText: isWrangler ? '\$' : '%',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              EasyLoading.show(status: "Removing override...");
              try {
                await FirebaseFirestore.instance.collection('users').doc(uid).update({
                  'customFeePercentage': FieldValue.delete(),
                  'customWranglerInstallPayout': FieldValue.delete(),
                });
                EasyLoading.showSuccess("Override removed.");
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                EasyLoading.showError("Error: $e");
              }
            },
            child: const Text("Remove Override", style: TextStyle(color: Colors.red)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val == null || val < 0) {
                EasyLoading.showError("Enter a valid number.");
                return;
              }
              EasyLoading.show(status: "Saving...");
              try {
                if (isWrangler) {
                  await FirebaseFirestore.instance.collection('users').doc(uid).update({
                    'customWranglerInstallPayout': val,
                  });
                } else {
                  if (val > 100) {
                    EasyLoading.showError("Fee cannot exceed 100%.");
                    return;
                  }
                  await FirebaseFirestore.instance.collection('users').doc(uid).update({
                    'customFeePercentage': val / 100,
                  });
                }
                EasyLoading.showSuccess("Custom split saved!");
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                EasyLoading.showError("Failed: $e");
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }
}

class _ApplicantListTab extends StatelessWidget {
  const _ApplicantListTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('waitlist')
          .orderBy('requestedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text("No applicants.", style: TextStyle(color: Colors.grey)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final uid = docs[index].id;
            return _ApplicantCard(uid: uid, data: data);
          },
        );
      },
    );
  }
}

class _ApplicantCard extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> data;

  const _ApplicantCard({required this.uid, required this.data});

  @override
  Widget build(BuildContext context) {
    final String name = data['fullName'] ?? data['email'] ?? 'Unknown';
    final String role = data['userType'] ?? 'Unknown';
    final String status = data['status'] ?? 'pending';
    final String email = data['email'] ?? '';
    final String phone = data['phone'] ?? 'No phone';
    final String address = data['address'] ?? 'No address';
    final String inviteCode = data['inviteCode'] ?? '';

    Color statusColor = Colors.orange;
    if (status == 'accepted') statusColor = Colors.green;
    if (status == 'declined') statusColor = Colors.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07),
        ),
      ),
      child: ExpansionTile(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text("$role • ${status.toUpperCase()}", style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
        childrenPadding: const EdgeInsets.all(16),
        children: [
          _infoRow("Email", email),
          _infoRow("Phone", phone),
          _infoRow("Address", address),
          if (data['driversLicense'] != null) _infoRow("License", data['driversLicense']),
          if (inviteCode.isNotEmpty) _infoRow("Invite Code", inviteCode),
          const SizedBox(height: 16),
          if (status == 'pending')
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton(
                  onPressed: () => _updateStatus(context, uid, 'declined'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text("Decline"),
                ),
                ElevatedButton(
                  onPressed: () => _updateStatus(context, uid, 'accepted'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text("Accept & Generate Code"),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Future<void> _updateStatus(BuildContext context, String waitlistId, String status) async {
    EasyLoading.show(status: 'Updating...');
    try {
      final functions = FirebaseFunctions.instance;
      await functions.httpsCallable('updateWaitlistStatus').call({
        'waitlistId': waitlistId,
        'status': status,
      });
      EasyLoading.showSuccess('Updated!');
    } catch (e) {
      EasyLoading.showError('Failed: $e');
    }
  }
}

