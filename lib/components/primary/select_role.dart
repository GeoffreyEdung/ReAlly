import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:really/components/primary/role_options.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/components/primary/action_button.dart';
import 'package:really/components/primary/input_field.dart';
import 'package:really/components/primary/success.dart';
import 'package:really/utils/sanitizer.dart';

class SelectRoleDialog extends StatelessWidget {
  const SelectRoleDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection("system")
              .doc("stats")
              .snapshots(),
          builder: (context, snapshot) {
            // If the stats document doesn't exist yet (no Cloud Functions deployed,
            // fresh database, etc.), treat all roles as OPEN so early users aren't
            // locked out. The gate only activates once real data flows in.
            final bool statsExist = snapshot.hasData && snapshot.data!.exists;

            int brokerCount = 0;
            int allyCount = 0;
            int wranglerCount = 0;

            if (statsExist) {
              final data = snapshot.data!.data() as Map<String, dynamic>;
              brokerCount = data['brokerCount'] ?? 0;
              allyCount = data['allyCount'] ?? 0;
              wranglerCount = data['wranglerCount'] ?? 0;
            }

            // 🧠 Supply Regulation Logic (Milestone 12)
            // If stats don't exist yet, everything is open (bootstrapping phase).
            // Once stats exist, enforce the ratio:
            //   Allies:    1 slot per 5 brokers (min 1 if ≥1 broker)
            //   Wranglers: 1 slot per 7 brokers (min 1 if ≥1 broker)
            bool allyAtCapacity = false;
            bool wranglerAtCapacity = false;
            int maxAllies = 0;
            int maxWranglers = 0;

            if (statsExist) {
              if (brokerCount == 0) {
                // Bootstrapping Phase: If no brokers exist yet, allow up to 10 freelancers
                // to join the platform to seed the marketplace.
                allyAtCapacity = allyCount >= 10;
                wranglerAtCapacity = wranglerCount >= 10;
                maxAllies = 10;
                maxWranglers = 10;
              } else {
                maxAllies = (brokerCount / 5).floor();
                if (maxAllies == 0) maxAllies = 1;
                allyAtCapacity = allyCount >= maxAllies;

                maxWranglers = (brokerCount / 7).floor();
                if (maxWranglers == 0) maxWranglers = 1;
                wranglerAtCapacity = wranglerCount >= maxWranglers;
              }

              // Apply Manual Admin Overrides
              final data = snapshot.data!.data() as Map<String, dynamic>;
              if (data['forceOpenAllies'] == true) {
                allyAtCapacity = false;
              }
              if (data['forceLockAllies'] == true) {
                allyAtCapacity = true;
              }
              if (data['forceOpenWranglers'] == true) {
                wranglerAtCapacity = false;
              }
              if (data['forceLockWranglers'] == true) {
                wranglerAtCapacity = true;
              }
            }

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 20),
                  const Text("Registration Openings",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  const SizedBox(height: 8),
                  const Text(
                    "We maintain a specific worker to broker ratio to ensure high value for our service providers.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 30),

                  // Broker - Always Open (They are the demand)
                  RoleOptionsBox(
                    boxText: "Broker (Agent)",
                    subtitle: "Open - Joining the network",
                    onTap: () => selectRole(context, UserType.broker),
                  ),

                  // Ally - 1:5 Ratio
                  RoleOptionsBox(
                    boxText: "Ally (Freelancer)",
                    subtitle: allyAtCapacity
                        ? "At Capacity - Join Waitlist"
                        : (!statsExist
                            ? "Open - Accepting signups"
                            : "Open - ${(maxAllies - allyCount).clamp(0, 999)} spot${(maxAllies - allyCount) == 1 ? '' : 's'} left"),
                    isDisabled: allyAtCapacity,
                    onTap: () {
                      if (allyAtCapacity) {
                        _showWaitlistDialog(context, UserType.ally);
                      } else {
                        selectRole(context, UserType.ally);
                      }
                    },
                  ),

                  // Sign Wrangler - 1:7 Ratio
                  RoleOptionsBox(
                    boxText: "Sign Wrangler",
                    subtitle: wranglerAtCapacity
                        ? "At Capacity - Join Waitlist"
                        : (!statsExist
                            ? "Open - Accepting signups"
                            : "Open - ${(maxWranglers - wranglerCount).clamp(0, 999)} spot${(maxWranglers - wranglerCount) == 1 ? '' : 's'} left"),
                    isDisabled: wranglerAtCapacity,
                    onTap: () {
                      if (wranglerAtCapacity) {
                        _showWaitlistDialog(context, UserType.signWrangler);
                      } else {
                        selectRole(context, UserType.signWrangler);
                      }
                    },
                  ),

                  // Ad Sales Rep role option commented out (Ad Sales inactive)
                  // RoleOptionsBox(
                  //   boxText: "Ad Sales Rep",
                  //   subtitle: "Open - Advertising network",
                  //   onTap: () => selectRole(context, UserType.adSalesRep),
                  // ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          }),
    );
  }

  void selectRole(BuildContext context, UserType userType) {
    Navigator.pop(context, userType);
  }

  void _showWaitlistDialog(BuildContext context, UserType userType) {
    final TextEditingController emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.hourglass_empty, size: 50, color: Colors.blue),
              const SizedBox(height: 20),
              const Text(
                "Position at Capacity",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 10),
              const Text(
                "We limit seats based on Broker volume to ensure our providers stay busy. Join the waitlist to be notified when a spot opens.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              InputField(
                controller: emailController,
                fieldName: "Email Address",
                hintText: "your@email.com",
              ),
              const SizedBox(height: 20),
              ActionButton(
                title: "Join Waitlist",
                onPressed: () async {
                  final email = Sanitizer.sanitize(emailController.text.trim());
                  if (email.isEmpty || !email.contains('@')) {
                    EasyLoading.showError("Please enter a valid email");
                    return;
                  }

                  EasyLoading.show(status: "Adding you...");

                  try {
                    final HttpsCallable callable = FirebaseFunctions.instance
                        .httpsCallable('joinWaitlist');
                    await callable.call({
                      "email": email,
                      "role": userType.name,
                    });

                    EasyLoading.dismiss();
                    if (!context.mounted) return;
                    Navigator.pop(context); // Close dialog

                    showSuccessDialog(
                        context: context,
                        successMessage:
                            "You've been added to the waitlist! We will notify you when a spot open up.",
                        onTap: () {});
                  } catch (e) {
                    EasyLoading.dismiss();
                    if (e is FirebaseFunctionsException) {
                      EasyLoading.showError(e.message ?? "Request failed");
                    } else {
                      EasyLoading.showError(
                          "Something went wrong. Please try again.");
                    }
                  }
                },
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Maybe later",
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
