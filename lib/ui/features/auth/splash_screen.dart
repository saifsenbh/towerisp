import 'package:flutter/material.dart';
import '../../core/animations/app_animations.dart';
import '../../core/theme/app_theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TowerSignalBackground(
        child: Center(
          child: StaggeredFadeSlide(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TowerBrandMark(size: 86),
                const SizedBox(height: 24),
                Text(
                  'TowerISP',
                  style: context.textTheme.headlineLarge?.copyWith(
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'منصة إدارة أبراج الإنترنت والمشتركين',
                  style: context.textTheme.bodySmall?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: 148,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: const LinearProgressIndicator(
                      minHeight: 4,
                      backgroundColor: Color(0x2606B6D4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
