import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:really/components/constants/user_type.dart';
import 'package:really/screens/agents/bottom%20tabs/buttom_tabs.dart';
import 'package:really/screens/freelancer/bottom%20tabs/buttom_tabs.dart';
import 'package:really/screens/onboarding/login.dart';
import 'package:really/screens/onboarding/splash_screen.dart';
import 'package:really/utils/app_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: ReallyApp(),
    ),
  );
}

class ReallyApp extends StatelessWidget {
  ReallyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReAlly',
      builder: EasyLoading.init(),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
        ),
        useMaterial3: true,
      ),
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
          return _HomeRouter(uid: authSnap.data!.uid);
        },
      ),
    );
  }
}

class _HomeRouter extends StatelessWidget {
  const _HomeRouter({required this.uid, super.key});
  final String uid;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, docSnap) {
        if (docSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = docSnap.data?.data() ?? {};
        final userType = fromString(data['userType']);

        // Optional: update provider AFTER the frame to avoid build-phase notifies
        WidgetsBinding.instance.addPostFrameCallback((_) {
          context.read<AppProvider>().setUserType(userType);
        });

        switch (userType) {
          case UserType.agent:
            return const AgentsBottomTabsScreen();
          case UserType.freelancer:
            return const FreelancerBottomTabsScreen();
          default:
            // Fallback if userType missing/unknown
            return LoginScreen(); // or a RoleSelect/Setup screen you prefer
        }
      },
    );
  }
}
