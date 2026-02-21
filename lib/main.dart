import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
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
import 'package:really/utils/app_theme.dart';
import 'package:really/components/constants/compliance_agreements.dart';
import 'package:really/screens/sign_wrangler/bottom%20tabs/sign_wrangler_buttom_tabs.dart';
import 'package:really/utils/app_provider.dart';
import 'package:really/services/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize FCM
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
      builder: EasyLoading.init(),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: context.select((AppProvider p) => p.themeMode),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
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

          // Check email verification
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
    _userFuture =
        FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _userFuture,
      builder: (context, docSnap) {
        if (docSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = docSnap.data?.data() ?? {};

        // Admin Bypass Exception
        UserType userType = UserType.none;
        bool complianceAccepted = false;

        if (FirebaseAuth.instance.currentUser?.email?.toLowerCase() ==
            'admin@re-ally.com') {
          userType = UserType.admin;
          complianceAccepted = true; // Admins don't need compliance
        } else {
          userType = fromString(data['userType']);
          complianceAccepted = data['complianceAccepted'] ?? false;
        }

        // Update provider AFTER the frame to avoid build-phase notifies
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            context.read<AppProvider>().setUserType(userType);
          }
        });

        // Check compliance acceptance
        if (!complianceAccepted) {
          return _buildComplianceScreen(userType);
        }

        switch (userType) {
          case UserType.broker:
            return const BrokerBottomTabsScreen();
          case UserType.ally:
            return const AllyBottomTabsScreen();
          case UserType.signWrangler:
            return const SignWranglerBottomTabsScreen();
          case UserType.admin:
            return const AdminHomeScreen();
          default:
            return LoginScreen();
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

    return ComplianceScreen(
      agreementText: agreementText,
      userType: userType,
      requiresDocuments: requiresDocuments,
    );
  }
}
