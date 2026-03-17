import 'package:career_app/screens/home_screen.dart';
import 'package:career_app/screens/login_screen.dart';
import 'package:career_app/screens/signup_screen.dart';
import 'package:career_app/screens/wrapper_screen.dart';
import 'package:career_app/screens/profile_screen.dart';
import 'package:career_app/providers/app_settings_provider.dart';
import 'package:career_app/providers/backend_provider.dart';
import 'screens/splash_screen.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:career_app/assessments_tier/assessment_tier1.dart';
import 'package:career_app/assessments_tier/assessment_tier2.dart';
import 'package:career_app/assessments_tier/assessment_tier3.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
        ChangeNotifierProvider(create: (_) => BackendProvider()),
      ],
      child: Consumer<AppSettingsProvider>(
        builder: (context, settings, child) {
          return MaterialApp(
            title: 'Career App',
            debugShowCheckedModeBanner: false,

            // 🌗 LIGHT THEME
            theme: ThemeData(
              brightness: Brightness.light,
              useMaterial3: true,
              scaffoldBackgroundColor: const Color(0xFFF8F9FD),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF163BB6),
                elevation: 0,
              ),
            ),

            // 🌑 DARK THEME
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              useMaterial3: true,
              scaffoldBackgroundColor: const Color(0xFF121212),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1E1E1E),
                elevation: 0,
              ),
            ),

            // 🎨 Dynamic Theme Mode from Provider
            themeMode: settings.themeMode,

            // 🔠 Global Font Scaling
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaleFactor: settings.fontScale),
                child: child!,
              );
            },

            initialRoute: '/splash',

            routes: {
              '/splash': (_) => const SplashScreen(),
              '/': (_) => const WrapperScreen(),
              '/home': (_) => const HomeScreen(),
              '/login': (_) => const LoginScreen(),
              '/signup': (_) => const SignUpScreen(),
              '/profile': (_) => const ProfileScreen(),
              '/assessment_tier3': (_) => const AssessmentTier3(),
              '/assessment_tier2': (_) => const AssessmentTier2(),
              '/assessment_tier1': (_) => const AssessmentTier1(),
            },
          );
        },
      ),
    );
  }
}
