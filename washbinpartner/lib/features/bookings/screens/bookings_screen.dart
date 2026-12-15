import 'package:flutter/material.dart';
import 'package:washbinpartner/app/app_services_scope.dart';
import 'package:washbinpartner/core/api/api_exception.dart';
import 'package:washbinpartner/core/theme/app_theme.dart';
import 'package:washbinpartner/features/jobs/domain/job_offer.dart';
import 'package:washbinpartner/features/jobs/domain/partner_dashboard.dart';

/// A recent view of bookings assigned to this partner. The Jobs tab holds the
/// full completed and cancelled history and the actions for an active job.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, this.onOpenJobs});

  final VoidCallback? onOpenJobs;

  @override
  State<BookingsScreen> createState() => BookingsScreenState();
}

class BookingsScreenState extends State<BookingsScreen> {
  PartnerDashboard? _dashboard;
  String? _error;
  bool _requested = false;
  bool _isLoading = false;

  /// Called by the tab shell each time Bookings becomes visible.
  Future<void> refresh() async {
    if (_isLoading) return;
    setState(() {
      _requested = true;
      _isLoading = true;
      _error = null;
    });
    try {
      final dashboard = await AppServicesScope.of(context).jobExecution
          .getDashboard();
      if (mounted) setState(() => _dashboard = dashboard);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<JobBookingSummary> _recentBookings(PartnerDashboard dashboard) {
    final rows = <JobBookingSummary>[];
    final seen = <String>{};
    for (final booking in [
      if (dashboard.activeJob != null) dashboard.activeJob!,
      ...dashboard.recentJobs,
    ]) {
      if (seen.add(booking.id)) rows.add(booking);
    }
    return rows;
  }

  void _showDetails(JobBookingSummary booking) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _BookingDetailsSheet(booking: booking),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_requested) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 0),
        child: _BookingsHeader(),
      );
    }
    final dashboard = _dashboard;
    final rows = dashboard == null
        ? const <JobBookingSummary>[]
        : _recentBookings(dashboard);
    return RefreshIndicator(
      color: AppTheme.accentInk,
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const _BookingsHeader(),
          const SizedBox(height: 20),
          if (_isLoading && dashboard == null)
            const _MessageCard(
              icon: Icons.calendar_month_outlined,
              title: 'Loading bookings',
              message: 'Getting your latest assignments.',
              loading: true,
            )
          else if (_error != null && dashboard == null)
            _MessageCard(
              icon: Icons.wifi_off_rounded,
              title: 'Could not load bookings',
              message: _error!,
              actionLabel: 'Try again',
              onAction: refresh,
            )
          else if (dashboard != null) ...[
            _TodayOverview(period: dashboard.today),
            const SizedBox(height: 25),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent bookings',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.onOpenJobs,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('View Jobs'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_error != null) ...[
              Text(
                _error!,
                style: const TextStyle(color: AppTheme.accentInk, fontSize: 12),
              ),
              const SizedBox(height: 10),
            ],
            if (rows.isEmpty)
              _MessageCard(
                icon: Icons.event_available_outlined,
                title: 'No bookings yet',
                message: 'Your latest assigned services will appear here.',
                actionLabel: 'Open jobs',
                onAction: widget.onOpenJobs,
              )
            else
              for (final booking in rows) ...[
                _BookingCard(
                  booking: booking,
                  onTap: () => _showDetails(booking),
                ),
                if (booking != rows.last) const SizedBox(height: 12),
              ],
            const SizedBox(height: 12),
            const Text(
              'Shows your latest assigned bookings. Open Jobs for active work and full history.',
              style: TextStyle(
                color: AppTheme.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BookingsHeader extends StatelessWidget {
  const _BookingsHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bookings',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.9,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Your assigned services at a glance',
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
            Icons.calendar_month_outlined,
            color: AppTheme.ink,
            size: 26,
          ),
        ),
      ],
    );
  }
}

class _TodayOverview extends StatelessWidget {
  const _TodayOverview({required this.period});
  final PartnerDashboardPeriod period;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppTheme.paleYellow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.softYellow),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Today at a glance',
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CountTile(
                  value: period.upcomingJobs,
                  label: 'Upcoming',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CountTile(
                  value: period.completedJobs,
                  label: 'Completed',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CountTile(
                  value: period.cancelledJobs,
                  label: 'Cancelled',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({required this.value, required this.label});
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onTap});
  final JobBookingSummary booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEEEDE9)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ink.withValues(alpha: 0.045),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.paleYellow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.home_repair_service_outlined,
                      color: AppTheme.ink,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      booking.service.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusPill(status: booking.status),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                booking.customer.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                booking.address.areaLine.isEmpty
                    ? booking.address.oneLine
                    : booking.address.areaLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 13),
              const Divider(height: 1, color: Color(0xFFEEEDE9)),
              const SizedBox(height: 11),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: AppTheme.accentInk,
                    size: 17,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      booking.scheduledLabel,
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (booking.price != null)
                    Text(
                      booking.price!.displayLabel,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppTheme.ink,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final JobBookingStatus status;

  @override
  Widget build(BuildContext context) {
    final done = status == JobBookingStatus.completed;
    final cancelled = status == JobBookingStatus.cancelled;
    final color = done
        ? AppTheme.green
        : cancelled
        ? const Color(0xFFB42318)
        : AppTheme.accentInk;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: AppTheme.paleYellow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.softYellow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: AppTheme.ink, size: 28),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (loading) ...[
            const SizedBox(height: 15),
            const CircularProgressIndicator(),
          ] else if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 15),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _BookingDetailsSheet extends StatelessWidget {
  const _BookingDetailsSheet({required this.booking});
  final JobBookingSummary booking;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Booking details',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 15),
            _DetailLine(label: 'Service', value: booking.service.name),
            _DetailLine(label: 'Customer', value: booking.customer.name),
            if (booking.customer.phone != null)
              _DetailLine(label: 'Phone', value: booking.customer.phone!),
            _DetailLine(label: 'Status', value: booking.status.label),
            _DetailLine(label: 'Scheduled', value: booking.scheduledLabel),
            _DetailLine(label: 'Address', value: booking.address.oneLine),
            _DetailLine(label: 'Booking ID', value: booking.reference),
            if (booking.price != null)
              _DetailLine(label: 'Amount', value: booking.price!.displayLabel),
            if (booking.notes != null)
              _DetailLine(label: 'Notes', value: booking.notes!),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppTheme.ink,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
