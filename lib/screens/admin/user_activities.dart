import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/components/secondary/for-admin/user_activities_item_card.dart';
import 'package:really/utils/really_colors.dart';

class UserActivitiesScreen extends StatefulWidget {
  const UserActivitiesScreen({super.key});

  @override
  State<UserActivitiesScreen> createState() => _UserActivitiesScreenState();
}

class _UserActivitiesScreenState extends State<UserActivitiesScreen> {
  int selectedIndex = 0;

  final List<String> tabs = ["Agents", "Photographer", "Installer"];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      appBar: AppBar(
        title: const Text("User activities", style: TextStyle(fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tab Switcher
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: List.generate(tabs.length, (index) {
                    final isSelected = index == selectedIndex;
                    return GestureDetector(
                      onTap: () => setState(() => selectedIndex = index),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ReallyColors.softBlueGrey2
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          tabs[index],
                          style: TextStyle(
                            fontSize: 16,
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 30),

              // Content
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('userType',
                          isEqualTo: tabs[selectedIndex] == 'Photographer'
                              ? 'Photographer'
                              : tabs[selectedIndex] == 'Installer'
                                  ? 'Sign Wrangler'
                                  : 'Ally')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          "No users found",
                          style: TextStyle(
                              fontSize: 16,
                              color: Theme.of(context).colorScheme.outline),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        return UserActivitiesItemCard(
                          name: data['fullName'] ?? "Unknown",
                          jobsCompleted:
                              (data['jobsCompleted'] ?? 0).toString(),
                          totalEarned:
                              "\$${(data['totalEarned'] ?? 0).toStringAsFixed(0)}",
                          ongoingJob:
                              (data['hasOngoingJob'] ?? false) ? "Yes" : "No",
                          photoURL: data['photoURL'],
                          onTap: () {},
                          statusColor: ReallyColors.semiTransparent2,
                        );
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
}
