import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:washbinpartner/core/theme/app_theme.dart';
import 'package:washbinpartner/features/common/widgets/washbin_logo.dart';
import 'package:washbinpartner/features/splash/widgets/splash_motion_background.dart';

/// Animated startup branding shared with the Washbin customer app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _motionController;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _introController.dispose();
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_introController, _motionController]),
        builder: (context, child) {
          final intro = Curves.easeOutBack.transform(_introController.value);
          final softIntro = Curves.easeOutCubic.transform(
            _introController.value,
          );
          final float = math.sin(_motionController.value * math.pi * 2);

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppTheme.paleYellow,
                  AppTheme.washbinYellow,
                  Color(0xFFE9B900),
                ],
              ),
            ),
            child: Stack(
              children: [
                SplashMotionBackground(progress: _motionController.value),
                Center(
                  child: Transform.translate(
                    offset: Offset(0, 28 * (1 - softIntro) + float * 5),
                    child: Opacity(
                      opacity: softIntro,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.rotate(
                            angle: float * 0.04,
                            child: Transform.scale(
                              scale: intro.clamp(0.0, 1.0),
                              child: const WashbinLogo(size: 128),
                            ),
                          ),
                          const SizedBox(height: 30),
                          const Text(
                            'Washbin',
                            style: TextStyle(
                              color: AppTheme.ink,
                              fontSize: 46,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'PARTNER',
                            style: TextStyle(
                              color: AppTheme.accentInk,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white),
                            ),
                            child: const Text(
                              'Work that comes to you.',
                              style: TextStyle(
                                color: AppTheme.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 46,
                  child: _SplashProgress(value: _motionController.value),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SplashProgress extends StatelessWidget {
  const _SplashProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(4, (index) {
        final isActive = value > index / 4;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: 5,
            margin: EdgeInsets.only(right: index == 3 ? 0 : 8),
            decoration: BoxDecoration(
              color: isActive
                  ? AppTheme.ink
                  : AppTheme.ink.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }),
    );
  }
}
