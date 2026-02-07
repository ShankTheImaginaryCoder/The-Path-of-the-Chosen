import 'dart:async';

import 'package:career_app/wrapper_screen.dart';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  void _startLoading() {
    // Simulate loading progress and navigate when done
    const total = 25; // increments
    int tick = 0;
    Timer.periodic(const Duration(milliseconds: 80), (timer) {
      tick++;
      setState(() => _progress = tick / total);
      if (tick >= total) {
        timer.cancel();
        Navigator.pushReplacementNamed(context, '/');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF9F6FF), Color(0xFFF3F0FF)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Illustration - expects asset at assets/splash.png
                SizedBox(
                  width: 400,
                  height: 520,
                  child: Image.asset('assets/splash.png', fit: BoxFit.fill),
                ),
                const SizedBox(height: 18),

                // A subtle rounded progress track to mimic the image
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 12,
                      backgroundColor: Colors.white.withOpacity(0.7),
                      color: const Color.fromARGB(255, 89, 100, 244),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Text('Mapping your future path...', style: TextStyle(fontSize: 16, color: Colors.grey.shade700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
