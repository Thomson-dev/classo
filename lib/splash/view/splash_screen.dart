import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import '../../onboarding/view/onboarding_screen.dart';

const _cream = Color(0xFFFFF6EC);
const _blue = Color(0xFF3E64F0);
const _dark = Color(0xFF1B2540);
const _muted = Color(0xFF7E8CA0);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() {
    return _SplashScreenState();
  }
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
    _timer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 400),
            pageBuilder:
                (
                  BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                ) {
                  return const OnboardingScreen();
                },
            transitionsBuilder:
                (
                  BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child,
                ) {
                  return FadeTransition(opacity: animation, child: child);
                },
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: Image.asset(
                'assets/timetable_mark.png',
                width: 52,
                height: 52,
                color: Colors.white,
                errorBuilder:
                    (BuildContext context, Object error, StackTrace? stack) {
                      return const Icon(
                        Icons.star,
                        color: Colors.white,
                        size: 52,
                      );
                    },
              ),
            ),

            const SizedBox(height: 28),

            // Brand Title
            const Text(
              'classo',
              style: TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w800,
                color: _dark,
                letterSpacing: -1.0,
              ),
            ),
            const SizedBox(height: 10),

            // Tagline
            const Text(
              'Your time. Your campus rhythm.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: _muted,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
