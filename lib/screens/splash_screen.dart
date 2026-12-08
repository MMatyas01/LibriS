import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/splash/animated_libris_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double logoWidth = math.min(
              constraints.maxWidth * 0.92,
              constraints.maxHeight * 0.82,
            );

            return Center(
              child: SizedBox(
                width: logoWidth.clamp(260.0, 420.0),
                // Átadjuk az onCompleted callbacket, hogy az animáció elinduljon.
                child: AnimatedLibrisLogo(
                  onCompleted: () {},
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}