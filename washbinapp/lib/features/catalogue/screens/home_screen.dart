import 'package:flutter/material.dart';
import 'package:washbinapp/app/app_services.dart';
import 'package:washbinapp/app/app_services_scope.dart';
import 'package:washbinapp/app/router/app_router.dart';
import 'package:washbinapp/core/api/api_exception.dart';
import 'package:washbinapp/core/async/async_controller.dart';
import 'package:washbinapp/core/session/session_scope.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/core/async/async_state.dart';
import 'package:washbinapp/core/widgets/app_empty_view.dart';
import 'package:washbinapp/core/widgets/app_error_view.dart';
import 'package:washbinapp/core/widgets/app_loading_indicator.dart';
import 'package:washbinapp/features/catalogue/data/catalogue_repository.dart';
import 'package:washbinapp/features/catalogue/domain/category.dart';
import 'package:washbinapp/features/catalogue/domain/home_catalogue.dart';
import 'package:washbinapp/features/catalogue/domain/service.dart';
import 'package:washbinapp/features/catalogue/widgets/category_card.dart';
import 'package:washbinapp/features/catalogue/widgets/section_heading.dart';
import 'package:washbinapp/features/bookings/domain/booking.dart';
import 'package:washbinapp/features/bookings/widgets/active_booking_card.dart';
import 'package:washbinapp/features/catalogue/widgets/service_card.dart';
import 'package:washbinapp/features/common/widgets/washbin_logo.dart';
import 'package:washbinapp/features/notifications/widgets/unread_badge.dart';

/// The Home tab: who you are, what you can book, and a shortcut to the
/// services the catalogue leads with.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AsyncController<HomeCatalogue>? _catalogue;

  /// Loaded separately from the catalogue, and allowed to fail on its own: a
  /// bookings outage must not stop a customer browsing services.
  ///
  /// This is what reconnects someone to a booking in progress after they
  /// close and reopen the app.
  AsyncController<_ActiveBooking?>? _active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Built here rather than in initState because the repository comes from
    // an inherited widget. Guarded so a rebuild does not refetch.
    if (_catalogue != null) {
      return;
    }
    final services = AppServicesScope.of(context);
    _catalogue = AsyncController(() => _read(services.catalogue))..load();
    _active = AsyncController(() => _readActive(services))..load();
  }

  static Future<HomeCatalogue> _read(CatalogueRepository repository) async {
    final results = await Future.wait([
      repository.getCategories(),
      repository.getServices(),
    ]);

    return HomeCatalogue(
      categories: results[0] as List<Category>,
      popularServices: (results[1] as List<Service>)
          .take(HomeCatalogue.popularLimit)
          .toList(growable: false),
    );
  }

  /// The newest booking that has not finished — completed and cancelled ones
  /// are deliberately never shown as active.
  static Future<_ActiveBooking?> _readActive(AppServices services) async {
    final bookings = await services.bookings.getMyBookings();
    final active = bookings.where((booking) => !booking.status.isSettled);

    if (active.isEmpty) {
      return null;
    }

    // Only now is the service name worth a request. Most customers have no
    // booking in progress, and they should not pay for this lookup.
    final booking = active.first;
    String? name;
    try {
      name = (await services.catalogue.getService(booking.serviceId)).name;
    } on ApiException {
      // The service may have been taken down. The booking still matters.
    }

    return _ActiveBooking(
      booking: booking,
      serviceName: name ?? 'Your booking',
    );
  }

  @override
  void dispose() {
    _catalogue?.dispose();
    _active?.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([_catalogue!.refresh(), _active!.refresh()]);
  }

  Future<void> _openNotifications() async {
    final push = AppServicesScope.of(context).push;
    await Navigator.of(context).push(AppRouter.notifications());
    await push.refreshUnreadCount();
  }

  Future<void> _openTracking(_ActiveBooking active) async {
    await Navigator.of(context).push(
      AppRouter.bookingTracking(
        bookingId: active.booking.id,
        serviceName: active.serviceName,
        initial: active.booking,
      ),
    );
    // It may have been cancelled or completed while open.
    await _active?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _catalogue!;
    final customer = SessionScope.of(context).customer;

    return RefreshIndicator(
      color: AppTheme.red,
      onRefresh: _refreshAll,
      child: ListenableBuilder(
        listenable: Listenable.merge([controller, _active]),
        builder: (context, _) {
          return CustomScrollView(
            // Always scrollable, so pull-to-refresh still works when the
            // content is an empty state that does not fill the screen.
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _HomeHeader(
                  name: customer?.givenName ?? '',
                  onNotifications: _openNotifications,
                ),
              ),
              ..._activeBooking(),
              ..._body(controller),
            ],
          );
        },
      ),
    );
  }

  /// Absent while loading and after any failure: a banner that flickers in
  /// and out, or reports a problem the customer cannot act on, is worse than
  /// no banner.
  List<Widget> _activeBooking() {
    final active = _active?.state.valueOrNull;

    if (active == null) {
      return const [];
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: ActiveBookingCard(
            booking: active.booking,
            serviceName: active.serviceName,
            onView: () => _openTracking(active),
          ),
        ),
      ),
    ];
  }

  /// The catalogue is laid out as real slivers rather than a shrink-wrapped
  /// list inside one: a grid that measures its own height inside a viewport
  /// cannot report intrinsics, and the whole screen fails to lay out.
  List<Widget> _body(AsyncController<HomeCatalogue> controller) {
    return switch (controller.state) {
      AsyncLoading<HomeCatalogue>() => const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppLoadingIndicator.fullScreen(label: 'Loading services'),
        ),
      ],
      AsyncFailure<HomeCatalogue>(:final error) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppErrorView.fromException(error, onRetry: controller.load),
        ),
      ],
      AsyncData<HomeCatalogue>(:final value) ||
      AsyncRefreshing<HomeCatalogue>(:final value) => _catalogueSlivers(value),
    };
  }

  List<Widget> _catalogueSlivers(HomeCatalogue catalogue) {
    if (catalogue.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: AppEmptyView(
            title: 'No services yet',
            message:
                'Washbin is not live in your area just yet. Pull down to '
                'check again.',
            icon: Icons.home_repair_service_rounded,
          ),
        ),
      ];
    }

    return [
      if (catalogue.categories.isNotEmpty) ...[
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
        const SliverToBoxAdapter(
          child: SectionHeading(title: 'What do you need?'),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
        _CategoryGrid(categories: catalogue.categories),
      ],
      if (catalogue.popularServices.isNotEmpty) ...[
        const SliverToBoxAdapter(child: SizedBox(height: 21)),
        const SliverToBoxAdapter(
          child: SectionHeading(title: 'Popular services'),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 11)),
        _PopularServices(services: catalogue.popularServices),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 34)),
    ];
  }
}

/// A booking in progress, with the service name already looked up.
class _ActiveBooking {
  const _ActiveBooking({required this.booking, required this.serviceName});

  final Booking booking;
  final String serviceName;
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid.builder(
        itemCount: categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.8,
        ),
        itemBuilder: (context, index) {
          final category = categories[index];
          return CategoryCard(
            category: category,
            onTap: () =>
                Navigator.of(context)
                    .push(AppRouter.categoryServices(category)),
          );
        },
      ),
    );
  }
}

class _PopularServices extends StatelessWidget {
  const _PopularServices({required this.services});

  final List<Service> services;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList.separated(
        itemCount: services.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final service = services[index];
          return ServiceCard(
            service: service,
            onTap: () =>
                Navigator.of(context).push(AppRouter.serviceDetail(service)),
          );
        },
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name, required this.onNotifications});

  final String name;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: const BoxDecoration(
        color: AppTheme.washbinYellow,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const WashbinLogo(size: 40, showShadow: false),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WASHBIN',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          color: AppTheme.ink,
                          size: 13,
                        ),
                        SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            'Services at your doorstep',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ListenableBuilder(
                listenable: AppServicesScope.of(context).push,
                builder: (context, _) {
                  return UnreadBadge(
                    count: AppServicesScope.of(context).push.unreadCount,
                    child: IconButton(
                      onPressed: onNotifications,
                      icon: const Icon(Icons.notifications_none_rounded),
                      color: AppTheme.ink,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.72),
                        minimumSize: const Size(40, 40),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name.isEmpty ? 'Welcome' : 'Hi, $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Home care, zero hassle.',
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
              height: 1.03,
            ),
          ),
          const SizedBox(height: 13),
          const Row(
            children: [
              Expanded(
                child: _PromisePill(
                  icon: Icons.verified_user_rounded,
                  label: 'Verified pros',
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: _PromisePill(
                  icon: Icons.bolt_rounded,
                  label: 'Quick booking',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PromisePill extends StatelessWidget {
  const _PromisePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: AppTheme.ink),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.ink,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
