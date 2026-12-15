import 'package:flutter/material.dart';
import 'package:washbinpartner/app/app_services_scope.dart';
import 'package:washbinpartner/core/theme/app_theme.dart';
import 'package:washbinpartner/features/bookings/screens/bookings_screen.dart';
import 'package:washbinpartner/features/home/screens/home_screen.dart';
import 'package:washbinpartner/features/jobs/screens/jobs_screen.dart';
import 'package:washbinpartner/features/notifications/screens/notifications_screen.dart';
import 'package:washbinpartner/features/profile/screens/profile_screen.dart';

/// The approved partner's app, using the same floating navigation language as
/// the customer-facing Washbin app.
class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key});

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> {
  int _index = 0;
  final _jobsKey = GlobalKey<JobsScreenState>();
  final _bookingsKey = GlobalKey<BookingsScreenState>();

  void _select(int index) {
    setState(() => _index = index);
    if (index == 1) _jobsKey.currentState?.refresh();
    if (index == 2) _bookingsKey.currentState?.refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppServicesScope.of(context).push.onOpenJob = (_) {
      if (mounted) {
        _select(1);
      }
    };
    AppServicesScope.of(context).push.onForeground = (payload) {
      if (!mounted) {
        return;
      }
      final title = payload.title ?? 'Washbin update';
      final body = payload.body ?? 'Open Jobs for the latest status.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$title\n$body')));
    };
  }

  static const _tabs = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.work_outline_rounded),
      selectedIcon: Icon(Icons.work_rounded),
      label: 'Jobs',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: 'Bookings',
    ),
    NavigationDestination(
      icon: Icon(Icons.notifications_outlined),
      selectedIcon: Icon(Icons.notifications_rounded),
      label: 'Alerts',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.white,
      body: SafeArea(
        // IndexedStack rather than a swap, so a tab keeps its scroll position
        // and any in-flight request when the partner moves away and back.
        child: IndexedStack(
          index: _index,
          children: [
            HomeScreen(
              onOpenJobs: () => _select(1),
              onOpenProfile: () => _select(4),
              onOpenAlerts: () => _select(3),
            ),
            JobsScreen(key: _jobsKey),
            BookingsScreen(key: _bookingsKey, onOpenJobs: () => _select(1)),
            NotificationsScreen(onOpenJob: () => _select(1)),
            const ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ink.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: _FloatingNavigation(
              selectedIndex: _index,
              onSelected: _select,
              destinations: _tabs,
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavigation extends StatelessWidget {
  const _FloatingNavigation({
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.all(6),
      color: Colors.white,
      child: Row(
        children: [
          for (var index = 0; index < destinations.length; index++)
            Expanded(
              child: _FloatingDestination(
                destination: destinations[index],
                selected: index == selectedIndex,
                onTap: () => onSelected(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _FloatingDestination extends StatelessWidget {
  const _FloatingDestination({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = AppTheme.ink;

    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFFFDF72) : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(color: foreground, size: 22),
                  child: selected
                      ? (destination.selectedIcon ?? destination.icon)
                      : destination.icon,
                ),
                const SizedBox(height: 2),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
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
