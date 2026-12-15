import 'package:flutter/material.dart';
import 'package:washbinapp/app/app_services_scope.dart';
import 'package:washbinapp/app/router/app_router.dart';
import 'package:washbinapp/core/api/api_exception.dart';
import 'package:washbinapp/core/config/app_config.dart';
import 'package:washbinapp/core/session/session_scope.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/features/auth/data/phone_number_input.dart';

/// The profile tab. Editing lands in a later phase; for now this shows who is
/// signed in and provides the way out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;
  bool _isCheckingHealth = false;
  String? _healthResult;
  bool _isSweeping = false;
  String? _sweepResult;

  Future<void> _signOut() async {
    final session = SessionScope.read(context);
    setState(() => _isSigningOut = true);

    // No navigation here: AppGate rebuilds on the session change and the
    // signed-in half of the app stops existing.
    await session.signOut();
  }

  Future<void> _checkBackend() async {
    final health = AppServicesScope.of(context).health;
    setState(() {
      _isCheckingHealth = true;
      _healthResult = null;
    });

    try {
      final result = await health.check();
      if (mounted) {
        setState(() => _healthResult = result.summary);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _healthResult = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingHealth = false);
      }
    }
  }

  /// Runs the work the platform cron normally does — closing lapsed offers
  /// and waking scheduled bookings whose time has come.
  ///
  /// Here so a scheduled booking can be dispatched on demand rather than by
  /// waiting for the next cron tick.
  Future<void> _runSweep() async {
    final devTools = AppServicesScope.of(context).devTools;
    setState(() {
      _isSweeping = true;
      _sweepResult = null;
    });

    try {
      final result = await devTools.runDispatchSweep();
      if (mounted) {
        setState(() => _sweepResult = result.summary);
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _sweepResult = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSweeping = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = SessionScope.of(context).customer;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
      children: [
        const _ProfileHeader(),
        const SizedBox(height: 22),
        _IdentityCard(
          name: customer?.name ?? 'Your account',
          phone: customer == null ? null : formatForDisplay(customer.phone),
          email: customer?.email,
          profileImage: customer?.profileImage,
        ),
        const SizedBox(height: 28),
        const Text(
          'Your account',
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: 21,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEEEDE9)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ink.withValues(alpha: 0.045),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              _ProfileAction(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'Booking updates and service alerts',
                onTap: () =>
                    Navigator.of(context).push(AppRouter.notifications()),
              ),
              const Divider(
                height: 1,
                indent: 70,
                endIndent: 16,
                color: Color(0xFFEEEDE9),
              ),
              _ProfileAction(
                icon: Icons.location_on_outlined,
                title: 'Saved addresses',
                subtitle: 'Manage your service locations',
                onTap: () =>
                    Navigator.of(context).push(AppRouter.addressBook()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: _isSigningOut ? null : _signOut,
          icon: const Icon(Icons.logout_rounded, size: 20),
          label: Text(_isSigningOut ? 'Signing out...' : 'Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFB42318),
            backgroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            side: const BorderSide(color: Color(0xFFEEEDE9)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (!AppConfig.isProduction) ...[
          const SizedBox(height: 26),
          const Text(
            'Developer tools',
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          _DeveloperCard(
            baseUrl: AppConfig.baseUrl,
            environment: AppConfig.environment.name,
            result: _healthResult,
            isChecking: _isCheckingHealth,
            onCheck: _isCheckingHealth ? null : _checkBackend,
            sweepResult: _sweepResult,
            isSweeping: _isSweeping,
            onSweep: _isSweeping ? null : _runSweep,
          ),
        ],
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My profile',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.9,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Manage your Washbin account',
                style: TextStyle(
                  color: AppTheme.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE27F),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: AppTheme.ink,
            size: 27,
          ),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.name,
    required this.phone,
    required this.email,
    required this.profileImage,
  });

  final String name;
  final String? phone;
  final String? email;
  final String? profileImage;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? 'W'
        : name.trim().substring(0, 1).toUpperCase();
    final fallbackAvatar = Container(
      width: 65,
      height: 65,
      decoration: const BoxDecoration(
        color: AppTheme.ink,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: AppTheme.washbinYellow,
          fontSize: 29,
          fontWeight: FontWeight.w900,
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(27),
      child: Container(
        constraints: const BoxConstraints(minHeight: 145),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8E5), Color(0xFFFFE8A1)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -28,
              top: -42,
              child: CircleAvatar(
                radius: 91,
                backgroundColor: Color(0x66FFD43B),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
              child: Row(
                children: [
                  ClipOval(
                    child: profileImage == null
                        ? fallbackAvatar
                        : Image.network(
                            profileImage!,
                            width: 65,
                            height: 65,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                fallbackAvatar,
                          ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WASHBIN MEMBER',
                          style: TextStyle(
                            color: AppTheme.accentInk,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            height: 1.12,
                            letterSpacing: -0.6,
                          ),
                        ),
                        if (phone != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            phone!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (email != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            email!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppTheme.paleYellow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.ink, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// Build information and a manual connectivity check. Hidden in production
/// builds — startup never pings the server, so this is the way to confirm the
/// app is pointed at a backend that is actually up.
class _DeveloperCard extends StatelessWidget {
  const _DeveloperCard({
    required this.baseUrl,
    required this.environment,
    required this.result,
    required this.isChecking,
    required this.onCheck,
    required this.sweepResult,
    required this.isSweeping,
    required this.onSweep,
  });

  final String baseUrl;
  final String environment;
  final String? result;
  final bool isChecking;
  final VoidCallback? onCheck;
  final String? sweepResult;
  final bool isSweeping;
  final VoidCallback? onSweep;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Build: $environment',
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            baseUrl,
            style: const TextStyle(
              color: AppTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onCheck,
            icon: const Icon(Icons.network_check_rounded, size: 18),
            label: Text(
              isChecking ? 'Checking...' : 'Check backend connection',
            ),
          ),
          if (result != null)
            Text(
              result!,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          const Divider(height: 20, color: AppTheme.line),
          const Text(
            'Runs what the cron runs: lapsed offers, then scheduled '
            'bookings that are due.',
            style: TextStyle(
              color: AppTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          TextButton.icon(
            onPressed: onSweep,
            icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
            label: Text(isSweeping ? 'Running...' : 'Run dispatch sweep'),
          ),
          if (sweepResult != null)
            Text(
              sweepResult!,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
