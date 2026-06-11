import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['All', 'Brokers', 'Allies', 'Wranglers', 'Ad Reps'];
  final List<String?> _filters = [null, 'broker', 'ally', 'signWrangler', 'adSalesRep'];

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
        children: _filters.map((filter) => _UserListTab(roleFilter: filter)).toList(),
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
    final bool emailVerified = data['emailVerified'] == true;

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
          child: ListTile(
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
                    if (!emailVerified) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          EasyLoading.show(status: 'Verifying...');
                          try {
                            await FirebaseFirestore.instance.collection('users').doc(uid).update({
                              'emailVerified': true,
                            });
                            EasyLoading.showSuccess('Verified');
                          } catch(e) {
                            EasyLoading.showError('Error: $e');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                          ),
                          child: const Text('Verify Email', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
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
                  ],
                ),
              ],
            ),
            trailing: (role == 'ally' || role == 'signWrangler')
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
