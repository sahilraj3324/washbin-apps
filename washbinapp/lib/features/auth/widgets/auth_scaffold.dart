import 'package:flutter/material.dart';
import 'package:washbinapp/core/theme/app_theme.dart';

/// The shared, quiet frame for phone verification and account setup.
///
/// It deliberately mirrors the reference flow: white space, a centred brand,
/// one soft icon, strong rounded type, and no competing decorative chrome.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
    this.showSkip = false,
    this.onSkip,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onBack;
  final bool showSkip;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 38,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TopBar(
                          onBack: onBack,
                          showSkip: showSkip,
                          onSkip: onSkip,
                        ),
                        const SizedBox(height: 52),
                        _StepIcon(title: title),
                        const SizedBox(height: 28),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            title,
                            key: ValueKey(title),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.9,
                              height: 1.12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 36),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.showSkip,
    required this.onSkip,
  });

  final VoidCallback? onBack;
  final bool showSkip;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Text(
            'Washbin',
            style: TextStyle(
              color: AppTheme.accentInk,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.7,
            ),
          ),
          if (onBack != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppTheme.ink,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.paleYellow,
                ),
              ),
            ),
          if (showSkip)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onSkip, child: const Text('Skip')),
            ),
        ],
      ),
    );
  }
}

class _StepIcon extends StatelessWidget {
  const _StepIcon({required this.title});

  final String title;

  IconData get icon {
    final value = title.toLowerCase();
    if (value.contains('almost') || value.contains('name')) {
      return Icons.person_rounded;
    }
    if (value.contains('code') || value.contains('message')) {
      return Icons.sms_rounded;
    }
    return Icons.local_laundry_service_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 88,
        height: 88,
        decoration: const BoxDecoration(
          color: AppTheme.softYellow,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppTheme.accentInk, size: 38),
      ),
    );
  }
}
