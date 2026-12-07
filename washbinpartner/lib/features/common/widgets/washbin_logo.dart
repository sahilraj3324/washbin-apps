import 'package:flutter/material.dart';
import 'package:washbinpartner/core/theme/app_theme.dart';

class WashbinLogo extends StatelessWidget {
  const WashbinLogo({super.key, required this.size, this.showShadow = true});

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: AppTheme.ink.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 14),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 0.64,
            height: size * 0.64,
            decoration: const BoxDecoration(
              color: AppTheme.washbinYellow,
              shape: BoxShape.circle,
            ),
          ),
          Icon(
            Icons.cleaning_services_rounded,
            size: size * 0.54,
            color: AppTheme.ink,
          ),
          Positioned(
            right: size * 0.15,
            top: size * 0.16,
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(size * 0.09),
                border: Border.all(color: AppTheme.ink, width: 2),
              ),
              child: Icon(
                Icons.home_rounded,
                size: size * 0.15,
                color: AppTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
