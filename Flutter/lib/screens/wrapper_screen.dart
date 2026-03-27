import 'package:career_app/screens/home_screen.dart';
import 'package:career_app/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:career_app/services/session_manager.dart';
import 'package:flutter/material.dart';

class WrapperScreen extends StatefulWidget {
  const WrapperScreen({super.key});

  @override
  State<WrapperScreen> createState() => _WrapperScreenState();
}

class _WrapperScreenState extends State<WrapperScreen> {
  /// On startup, check for local session and Firebase user
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?> (
      future: SessionManager.loadSession(),
      builder: (context, sessionSnapshot) {
        // If session exists and FirebaseAuth has a user, go to Home
        final firebaseUser = FirebaseAuth.instance.currentUser;
        if (sessionSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (sessionSnapshot.data != null && firebaseUser != null) {
          // Auto-login: session found and Firebase user is valid
          return HomeScreen();
        } else {
          return LoginScreen();
        }
      },
    );
  }
}
