import 'package:flutter/material.dart';
import 'package:washbinapp/app/router/app_router.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/features/bookings/domain/booking_draft.dart';
import 'package:washbinapp/features/bookings/domain/booking_status.dart';
import 'package:washbinapp/features/bookings/domain/booking_time.dart';

/// When the customer wants the service, and anything the partner should know.
///
/// Booking type, schedule and notes are one screen rather than three pushes:
/// picking "Book now" answers all three at once, and only "Schedule" adds a
/// second question.
class BookingSetupScreen extends StatefulWidget {
  const BookingSetupScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingSetupScreen> createState() => _BookingSetupScreenState();
}

class _BookingSetupScreenState extends State<BookingSetupScreen> {
  late BookingDraft _draft = widget.draft;
  final _notes = TextEditingController();
  bool _showScheduleError = false;

  @override
  void initState() {
    super.initState();
    _notes.text = widget.draft.notes ?? '';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _setType(BookingType type) {
    setState(() {
      _showScheduleError = false;
      _draft = _draft.copyWith(
        bookingType: type,
        // An instant booking must carry no time at all — the API rejects one.
        clearSchedule: type == BookingType.instant,
      );
    });
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final current = _draft.scheduledAt ?? BookingTime.suggestion(now: now);

    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: now,
      lastDate: BookingTime.latest(now: now),
    );
    if (date == null || !mounted) {
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) {
      return;
    }

    setState(() {
      _showScheduleError = false;
      _draft = _draft.copyWith(
        scheduledAt: DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    });
  }

  void _review() {
    final draft = _draft.copyWith(notes: _notes.text);

    // Checked here so a bad time is corrected on this screen rather than by a
    // rejected request two screens later.
    if (!draft.isValid) {
      setState(() => _showScheduleError = true);
      return;
    }

    Navigator.of(context).push(AppRouter.bookingSummary(draft));
  }

  @override
  Widget build(BuildContext context) {
    final scheduleError = _showScheduleError ? _draft.validationError : null;

    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.ink,
        title: const Text(
          'When do you need it?',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const Text(
              'Book a home service',
              style: TextStyle(
                color: AppTheme.ink,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _TypeCard(
                    type: BookingType.instant,
                    title: 'Book now',
                    subtitle: 'Find help right away',
                    icon: Icons.bolt_rounded,
                    isSelected: !_draft.isScheduled,
                    onTap: () => _setType(BookingType.instant),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeCard(
                    type: BookingType.scheduled,
                    title: 'Schedule',
                    subtitle: 'Pick a date and time',
                    icon: Icons.calendar_month_rounded,
                    isSelected: _draft.isScheduled,
                    onTap: () => _setType(BookingType.scheduled),
                  ),
                ),
              ],
            ),
            if (_draft.isScheduled) ...[
              const SizedBox(height: 16),
              _ScheduleRow(
                scheduledAt: _draft.scheduledAt,
                onPick: _pickDateTime,
              ),
              if (scheduleError != null) ...[
                const SizedBox(height: 10),
                Text(
                  scheduleError,
                  style: const TextStyle(
                    color: AppTheme.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 28),
            const Text(
              'Anything we should know?',
              style: TextStyle(
                color: AppTheme.ink,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notes,
              maxLines: 4,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText:
                    'Gate code, parking, pets, or anything else that helps.',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _review,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Review booking'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final BookingType type;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppTheme.paleYellow : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 164,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? AppTheme.washbinYellow : AppTheme.line,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppTheme.softYellow,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppTheme.accentInk, size: 22),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: isSelected ? AppTheme.accentInk : AppTheme.muted,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({required this.scheduledAt, required this.onPick});

  final DateTime? scheduledAt;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final when = scheduledAt;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.line),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded, color: AppTheme.red),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      when == null ? 'Pick a date and time' : 'Arriving',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      when == null
                          ? 'Not chosen yet'
                          : BookingTime.describe(when),
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_calendar_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
