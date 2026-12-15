import 'package:flutter/material.dart';
import 'package:washbinapp/app/app_services.dart';
import 'package:washbinapp/app/app_services_scope.dart';
import 'package:washbinapp/app/router/app_router.dart';
import 'package:washbinapp/core/api/api_exception.dart';
import 'package:washbinapp/core/async/async_controller.dart';
import 'package:washbinapp/core/async/async_state.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/core/widgets/app_empty_view.dart';
import 'package:washbinapp/core/widgets/app_error_view.dart';
import 'package:washbinapp/core/widgets/app_loading_indicator.dart';
import 'package:washbinapp/core/widgets/remote_image.dart';
import 'package:washbinapp/features/addresses/domain/address.dart';
import 'package:washbinapp/features/bookings/domain/booking.dart';
import 'package:washbinapp/features/bookings/widgets/active_booking_card.dart';
import 'package:washbinapp/features/catalogue/data/catalogue_repository.dart';
import 'package:washbinapp/features/catalogue/domain/category.dart';
import 'package:washbinapp/features/catalogue/domain/home_catalogue.dart';
import 'package:washbinapp/features/catalogue/domain/service.dart';
import 'package:washbinapp/features/notifications/widgets/unread_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onBrowseServices});

  final VoidCallback onBrowseServices;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AsyncController<HomeCatalogue>? _catalogue;
  AsyncController<List<Address>>? _addresses;
  AsyncController<_ActiveBooking?>? _active;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_catalogue != null) return;
    final services = AppServicesScope.of(context);
    _catalogue = AsyncController(() => _read(services.catalogue))..load();
    _addresses = AsyncController(services.addresses.getMyAddresses)..load();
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

  static Future<_ActiveBooking?> _readActive(AppServices services) async {
    final bookings = await services.bookings.getMyBookings();
    final active = bookings.where((booking) => !booking.status.isSettled);
    if (active.isEmpty) return null;
    final booking = active.first;
    String? name;
    try {
      name = (await services.catalogue.getService(booking.serviceId)).name;
    } on ApiException {
      // The booking still matters if its service was removed.
    }
    return _ActiveBooking(
      booking: booking,
      serviceName: name ?? 'Your booking',
    );
  }

  @override
  void dispose() {
    _catalogue?.dispose();
    _addresses?.dispose();
    _active?.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _catalogue!.refresh(),
      _addresses!.refresh(),
      _active!.refresh(),
    ]);
  }

  Future<void> _openNotifications() async {
    final push = AppServicesScope.of(context).push;
    await Navigator.of(context).push(AppRouter.notifications());
    await push.refreshUnreadCount();
  }

  Future<void> _openAddresses() async {
    await Navigator.of(context).push(AppRouter.addressBook());
    await _addresses?.refresh();
  }

  Future<void> _openTracking(_ActiveBooking active) async {
    await Navigator.of(context).push(
      AppRouter.bookingTracking(
        bookingId: active.booking.id,
        serviceName: active.serviceName,
        initial: active.booking,
      ),
    );
    await _active?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTheme.accentInk,
      onRefresh: _refreshAll,
      child: ListenableBuilder(
        listenable: Listenable.merge([_catalogue, _addresses, _active]),
        builder: (context, _) {
          final addresses = _addresses?.state.valueOrNull ?? const <Address>[];
          final address =
              addresses.where((item) => item.isDefault).firstOrNull ??
              addresses.firstOrNull;
          final active = _active?.state.valueOrNull;
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _LocationHeader(
                  address: address,
                  onAddress: _openAddresses,
                  onNotifications: _openNotifications,
                ),
              ),
              SliverToBoxAdapter(
                child: _HeroBanner(onBook: widget.onBrowseServices),
              ),
              if (active != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: ActiveBookingCard(
                      booking: active.booking,
                      serviceName: active.serviceName,
                      onView: () => _openTracking(active),
                    ),
                  ),
                ),
              ..._body(_catalogue!),
            ],
          );
        },
      ),
    );
  }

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
            message: 'Washbin is not live in your area just yet. Pull down to check again.',
            icon: Icons.home_repair_service_rounded,
          ),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: _CategoryStrip(
          categories: catalogue.categories,
          onBrowseServices: widget.onBrowseServices,
        ),
      ),
      if (catalogue.popularServices.isNotEmpty)
        SliverToBoxAdapter(
          child: _PopularSection(
            services: catalogue.popularServices,
            onViewAll: widget.onBrowseServices,
          ),
        ),
      SliverToBoxAdapter(
        child: _FirstBookingBanner(onTap: widget.onBrowseServices),
      ),
      const SliverToBoxAdapter(child: _WhyChooseUs()),
      const SliverToBoxAdapter(child: SizedBox(height: 120)),
    ];
  }
}

class _ActiveBooking {
  const _ActiveBooking({required this.booking, required this.serviceName});
  final Booking booking;
  final String serviceName;
}

class _LocationHeader extends StatelessWidget {
  const _LocationHeader({
    required this.address,
    required this.onAddress,
    required this.onNotifications,
  });
  final Address? address;
  final VoidCallback onAddress;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final selected = address;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Row(
        children: [
          InkWell(
            onTap: onAddress,
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_on_rounded,
                color: AppTheme.ink,
                size: 30,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onAddress,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          selected?.label.display ?? 'Choose location',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.ink,
                            letterSpacing: -0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 23),
                    ],
                  ),
                  Text(
                    selected == null
                        ? 'Add a delivery address'
                        : '${selected.fullAddress}, ${selected.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ListenableBuilder(
            listenable: AppServicesScope.of(context).push,
            builder: (context, _) => UnreadBadge(
              count: AppServicesScope.of(context).push.unreadCount,
              child: IconButton(
                tooltip: 'Notifications',
                onPressed: onNotifications,
                icon: const Icon(Icons.notifications_none_rounded, size: 27),
                color: AppTheme.ink,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.line),
                  minimumSize: const Size(48, 48),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onBook});
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          SizedBox(
            height: 205,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/washbin_home_banner.jpg',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                    Positioned(
                      left: 20,
                      top: 0,
                      bottom: 0,
                      width: constraints.maxWidth * 0.55,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Home care,\non demand.',
                            style: TextStyle(
                              color: AppTheme.ink,
                              fontSize: constraints.maxWidth < 350 ? 22 : 26,
                              fontWeight: FontWeight.w900,
                              height: 1.04,
                              letterSpacing: -1.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Trusted experts for cleaning, washing and more.',
                            maxLines: 3,
                            style: TextStyle(
                              color: Color(0xFF45413A),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Material(
                            color: AppTheme.ink,
                            borderRadius: BorderRadius.circular(30),
                            child: InkWell(
                              onTap: onBook,
                              borderRadius: BorderRadius.circular(30),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Book a Service',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 10,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.washbinYellow,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.line,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.line,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.categories,
    required this.onBrowseServices,
  });
  final List<Category> categories;
  final VoidCallback onBrowseServices;

  IconData _iconFor(Category category) {
    final value = '${category.slug} ${category.name}'.toLowerCase();
    if (value.contains('car') || value.contains('vehicle')) {
      return Icons.directions_car_outlined;
    }
    if (value.contains('laundry') || value.contains('wash')) {
      return Icons.local_laundry_service_outlined;
    }
    if (value.contains('repair') ||
        value.contains('plumb') ||
        value.contains('electric')) {
      return Icons.handyman_outlined;
    }
    if (value.contains('clean')) {
      return Icons.cleaning_services_outlined;
    }
    return Icons.home_repair_service_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 126,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 0),
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = index < categories.length ? categories[index] : null;
          final highlighted = index == 0;
          return Material(
            color: highlighted ? const Color(0xFFFFF1C4) : Colors.white,
            borderRadius: BorderRadius.circular(21),
            child: InkWell(
              onTap: category == null
                  ? onBrowseServices
                  : () =>
                        Navigator.of(context)
                            .push(AppRouter.categoryServices(category)),
              borderRadius: BorderRadius.circular(21),
              child: Container(
                width: 94,
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: highlighted ? AppTheme.softYellow : AppTheme.line,
                  ),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      category == null
                          ? Icons.grid_view_rounded
                          : _iconFor(category),
                      size: 37,
                      color: AppTheme.ink,
                    ),
                    Text(
                      category?.name ?? 'All Services',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PopularSection extends StatelessWidget {
  const _PopularSection({required this.services, required this.onViewAll});
  final List<Service> services;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Popular Services',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.ink,
                      letterSpacing: -0.8,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onViewAll,
                  label: const Text('View All'),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  iconAlignment: IconAlignment.end,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.accentInk,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 181,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: services.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final service = services[index];
                return _PopularCard(service: service);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({required this.service});
  final Service service;

  String? get _fallbackPhoto {
    final name = '${service.slug} ${service.name}'.toLowerCase();
    if (name.contains('car') && name.contains('wash')) {
      return 'assets/images/service_car_wash.jpg';
    }
    if (name.contains('laundry') || name.contains('clothes')) {
      return 'assets/images/service_laundry.jpg';
    }
    if (name.contains('clean')) {
      return 'assets/images/service_cleaning.jpg';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: () =>
            Navigator.of(context).push(AppRouter.serviceDetail(service)),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 156,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (service.imageUrl == null && _fallbackPhoto != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    _fallbackPhoto!,
                    width: 156,
                    height: 91,
                    fit: BoxFit.cover,
                  ),
                )
              else
                RemoteImage(
                  url: service.heroImageUrl,
                  fallbackIcon: Icons.cleaning_services_outlined,
                  width: 156,
                  height: 91,
                  borderRadius: 20,
                  iconSize: 36,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 0),
                child: Text(
                  service.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    height: 1.1,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 0, 9, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        service.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      width: 29,
                      height: 29,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE17A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FirstBookingBanner extends StatelessWidget {
  const _FirstBookingBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 28, 15, 0),
      child: Material(
        color: const Color(0xFFFFF7DA),
        borderRadius: BorderRadius.circular(25),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(25),
          child: Container(
            height: 170,
            padding: const EdgeInsets.fromLTRB(21, 15, 21, 14),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppTheme.washbinYellow,
                          borderRadius: BorderRadius.all(Radius.circular(7)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          child: Text(
                            'NEW TO WASHBIN?',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 9),
                      Text(
                        'Care starts here',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.ink,
                          letterSpacing: -0.8,
                        ),
                      ),
                      Text(
                        'Book your first service',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.local_offer_rounded,
                  size: 70,
                  color: Color(0xFFFFBA08),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WhyChooseUs extends StatelessWidget {
  const _WhyChooseUs();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 27, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Why choose us?',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppTheme.ink,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _benefit(Icons.verified_user_outlined, 'Verified\nExperts'),
              const SizedBox(width: 8),
              _benefit(Icons.calendar_month_outlined, 'Flexible\nBooking'),
              const SizedBox(width: 8),
              _benefit(Icons.headset_mic_outlined, 'Reliable\nSupport'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _benefit(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.paleYellow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: AppTheme.ink, size: 27),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
