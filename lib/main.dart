import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:really/screens/onboarding/pending_approval_screen.dart';
import 'package:really/components/layout/desktop_container.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/screens/broker/bottom%20tabs/broker_buttom_tabs.dart';
import 'package:really/screens/ally/bottom%20tabs/ally_buttom_tabs.dart';
import 'package:really/screens/admin/admin_home.dart';
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/onboarding/email_verification_screen.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/screens/onboarding/profile_setup_screen.dart';
import 'package:really/utils/app_theme.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/screens/ad_rep/bottom%20tabs/ad_rep_bottom_tabs.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:flutter_config/flutter_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FlutterConfig.loadEnvVariables();
  await Firebase.initializeApp();

  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  await PricingCalculator.initialize();

  String stripeKey = FlutterConfig.get('STRIPE_PUBLISHABLE_KEY') ?? '';
  if (stripeKey.isEmpty) {
    stripeKey = const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
  }

  if (stripeKey.isNotEmpty) {
    Stripe.publishableKey = stripeKey;
    await Stripe.instance.applySettings();
  } else {
    if (kDebugMode) {
      print('Warning: STRIPE_PUBLISHABLE_KEY is not set. Stripe payments will not work.');
    }
  }

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await NotificationService().initialize();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: ReallyApp(),
    ),
  );
}

class ReallyApp extends StatelessWidget {
  const ReallyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReAlly',
      builder: (context, child) {
        // Initialize EasyLoading
        child = EasyLoading.init()(context, child);
        // Wrap with GestureDetector for global unfocus
        return GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: child,
        );
      },
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: context.select((AppProvider p) => p.themeMode),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, authSnap) {
          if (authSnap.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!authSnap.hasData) {
            return SplashScreen();
          }

          final user = authSnap.data!;

          if (!user.emailVerified) {
            return const EmailVerificationScreen();
          }

          return _HomeRouter(uid: user.uid);
        },
      ),
    );
  }
}

class _HomeRouter extends StatefulWidget {
  const _HomeRouter({required this.uid});
  final String uid;

  @override
  State<_HomeRouter> createState() => _HomeRouterState();
}

class _HomeRouterState extends State<_HomeRouter> {
  late Future<DocumentSnapshot<Map<String, dynamic>>> _userFuture;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }
   
  void _loadUser() {
    setState(() {
      _userFuture = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .get()
          .timeout(const Duration(seconds: 10));
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _userFuture,
      builder: (context, docSnap) {
        if (docSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text("Synchronizing profile...",
                      style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
          );
        }

        if (docSnap.hasError || !docSnap.hasData) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 60),
                  const SizedBox(height: 16),
                  const Text("Connection Timeout or App Check Error",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 40),
                    child: Text(
                      "We couldn't reach the server. Please check your internet or retry.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _loadUser,
                    child: const Text("Retry Connection"),
                  ),
                  TextButton(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    child: const Text("Back to Login"),
                  ),
                ],
              ),
            ),
          );
        }

        final data = docSnap.data?.data() ?? {};

        UserType userType = UserType.none;
        bool complianceAccepted = false;

        if (FirebaseAuth.instance.currentUser?.email?.toLowerCase() ==
            'admin@re-ally.com') {
          userType = UserType.admin;
          complianceAccepted = true;
        } else {
          userType = fromString(data['userType']);
          complianceAccepted = data['complianceAccepted'] ?? false;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.read<AppProvider>().setUserType(userType);
          }
        });

        final bool profileCompleted = data['profileCompleted'] ?? false;
        if (userType != UserType.admin &&
            userType != UserType.none &&
            !profileCompleted) {
          return DesktopContainer(
            child: ProfileSetupScreen(userType: userType),
          );
        }

        if (!complianceAccepted) {
          return _buildComplianceScreen(userType);
        }

        // Approval Gate: Allies and Sign Wranglers must be approved by
        // an Admin before they can access the platform. Brokers are always
        // allowed in immediately. The isApproved flag is set in the Admin
        // portal via the user_management screen.
        final bool isApproved = data['isApproved'] ?? false;
        final bool requiresApproval =
            userType == UserType.ally || userType == UserType.signWrangler;
        if (requiresApproval && !isApproved) {
          return const DesktopContainer(child: PendingApprovalScreen());
        }

        switch (userType) {
          case UserType.broker:
            return const DesktopContainer(child: BrokerBottomTabsScreen());
          case UserType.ally:
            return const DesktopContainer(child: AllyBottomTabsScreen());
          case UserType.signWrangler:
            return const DesktopContainer(
                child: SignWranglerBottomTabsScreen());
          case UserType.admin:
            return const DesktopContainer(child: AdminHomeScreen());
          case UserType.adSalesRep:
            return const DesktopContainer(child: AdRepBottomTabsScreen());
          default:
            return const DesktopContainer(child: LoginScreen());
        }
      },
    );
  }

  Widget _buildComplianceScreen(UserType userType) {
    String agreementText;
    bool requiresDocuments = false;

    if (userType == UserType.broker) {
      agreementText = ComplianceAgreements.brokerAgreement;
    } else if (userType == UserType.ally) {
      agreementText = ComplianceAgreements.allyAgreement;
    } else if (userType == UserType.signWrangler) {
      agreementText = ComplianceAgreements.signWranglerAgreement;
      requiresDocuments = true;
    } else {
      agreementText = '';
    }

    return DesktopContainer(
      child: ComplianceScreen(
        agreementText: agreementText,
        userType: userType,
        requiresDocuments: requiresDocuments,
      ),
    );
  }
}
