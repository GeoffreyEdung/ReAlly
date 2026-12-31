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
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/onboarding/email_verification_screen.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/screens/onboarding/compliance_screen.dart';
import 'package:really/screens/onboarding/profile_setup_screen.dart';
import 'package:really/utils/app_theme.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
// import 'package:really/screens/ad_rep/bottom%20tabs/ad_rep_bottom_tabs.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:really/utils/pricing_calculator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Optional .env asset not present: $e');
  }
  await Firebase.initializeApp();

  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  await PricingCalculator.initialize();

  String stripeKey = dotenv.maybeGet('STRIPE_PUBLISHABLE_KEY') ?? '';
  if (stripeKey.isEmpty) {
    stripeKey = const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
  }

  if (stripeKey.isNotEmpty) {
    Stripe.publishableKey = stripeKey;
    await Stripe.instance.applySettings();
  } else {
    // Expected in some test environments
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

class ReallyApp extends StatefulWidget {
  const ReallyApp({super.key});

  @override
  State<ReallyApp> createState() => _ReallyAppState();
}

class _ReallyAppState extends State<ReallyApp> {
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = FirebaseAuth.instance.userChanges();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReAlly',
      builder: (context, child) {
        // Initialize EasyLoading
        child = EasyLoading.init()(context, child);
        // Wrap with GestureDetector for global unfocus
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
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
      themeAnimationDuration: const Duration(milliseconds: 280),
      themeAnimationCurve: Curves.easeOutCubic,
      home: StreamBuilder<User?>(
        stream: _authStream,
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
    _userFuture = _fetchUser(widget.uid);
  }

  @override
  void didUpdateWidget(covariant _HomeRouter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      setState(() {
        _userFuture = _fetchUser(widget.uid);
      });
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _fetchUser(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get()
        .timeout(const Duration(seconds: 10));
  }

  void _loadUser() {
    setState(() {
      _userFuture = _fetchUser(widget.uid);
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

        if (!docSnap.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text("Setting up your profile...",
                      style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
          );
        }

        final data = docSnap.data!.data() ?? {};

        UserType userType = fromString(data['userType']);
        bool complianceAccepted = data['complianceAccepted'] ?? false;

        if (userType == UserType.admin) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            FirebaseAuth.instance.signOut();
          });
          return const DesktopContainer(
            child: Scaffold(
              body: Center(
                child: Text("Administrators must log in via the Web CRM"),
              ),
            ),
          );
        }

        if (userType == UserType.none) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            FirebaseAuth.instance.signOut();
          });
          return const DesktopContainer(
            child: Scaffold(
              body: Center(
                child: Text(
                    "Invalid account type. Please sign up with a valid role."),
              ),
            ),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            final appProvider = context.read<AppProvider>();
            appProvider.setUserType(userType);
            final String name =
                (data['fullName'] ?? data['firstName'] ?? '').toString();
            if (name.isNotEmpty) appProvider.setUserName(name);

            // Extract zip code for geo-targeted ads (commented out - ad sales inactive)
            /*
            String? zip = data['zipCode'] ?? data['zip'];
            if ((zip == null || zip.isEmpty) && data['serviceAddress'] != null) {
              final match = RegExp(r'\b\d{5}\b').firstMatch(data['serviceAddress'].toString());
              if (match != null) zip = match.group(0);
            }
            if (zip != null && zip.isNotEmpty) {
              appProvider.setUserZipCode(zip);
            }
            */
          }
        });

        final bool profileCompleted = data['profileCompleted'] ?? false;
        if (userType != UserType.none && !profileCompleted) {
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
          // case UserType.adSalesRep:
          //   return const DesktopContainer(child: AdRepBottomTabsScreen());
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
      agreementText = ComplianceAgreements.brokerAgreement;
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
