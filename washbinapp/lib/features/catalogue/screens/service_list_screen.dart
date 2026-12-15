import 'package:flutter/material.dart';
import 'package:washbinapp/app/app_services_scope.dart';
import 'package:washbinapp/app/router/app_router.dart';
import 'package:washbinapp/core/async/async_controller.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/core/widgets/app_empty_view.dart';
import 'package:washbinapp/core/widgets/async_view.dart';
import 'package:washbinapp/features/catalogue/data/catalogue_repository.dart';
import 'package:washbinapp/features/catalogue/domain/category.dart';
import 'package:washbinapp/features/catalogue/domain/service.dart';
import 'package:washbinapp/features/catalogue/widgets/service_card.dart';

/// The Services tab and category drill-down share the same catalogue view.
class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key, this.category});

  final Category? category;

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  AsyncController<List<Service>>? _services;
  AsyncController<List<Category>>? _categories;
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_services != null) return;
    final repository = AppServicesScope.of(context).catalogue;
    _services = AsyncController(() => _read(repository))..load();
    if (widget.category == null) {
      // A categories outage should never prevent the service list loading.
      _categories = AsyncController(repository.getCategories)..load();
    }
  }

  Future<List<Service>> _read(CatalogueRepository repository) {
    final category = widget.category;
    return category == null
        ? repository.getServices()
        : repository.getServicesInCategory(category.id);
  }

  @override
  void dispose() {
    _search.dispose();
    _services?.dispose();
    _categories?.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _services!.refresh(),
      if (_categories != null) _categories!.refresh(),
    ]);
  }

  List<Service> _filtered(List<Service> services) {
    final query = _query.trim().toLowerCase();
    return services
        .where((service) {
          if (_selectedCategoryId != null &&
              service.categoryId != _selectedCategoryId) {
            return false;
          }
          if (query.isEmpty) return true;
          return '${service.name} ${service.description}'
              .toLowerCase()
              .contains(query);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _services!;
    final category = widget.category;
    final listenables = <Listenable>[controller, ?_categories];

    final content = ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final categories = _categories?.state.valueOrNull ?? const <Category>[];
        return Column(
          children: [
            if (category == null)
              _ServiceListHeader(
                search: _search,
                query: _query,
                categories: categories,
                selectedCategoryId: _selectedCategoryId,
                onSearch: (value) => setState(() => _query = value),
                onClear: () => setState(() {
                  _search.clear();
                  _query = '';
                }),
                onSelectCategory: (id) =>
                    setState(() => _selectedCategoryId = id),
              )
            else
              _ServiceSearch(
                search: _search,
                query: _query,
                onSearch: (value) => setState(() => _query = value),
                onClear: () => setState(() {
                  _search.clear();
                  _query = '';
                }),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.accentInk,
                onRefresh: _refreshAll,
                child: AsyncView<List<Service>>(
                  state: controller.state,
                  onRetry: controller.load,
                  loadingLabel: 'Loading services',
                  isEmpty: (services) => services.isEmpty,
                  empty: AppEmptyView(
                    title: category == null
                        ? 'No services yet'
                        : 'Nothing in ${category.name} yet',
                    message: controller.state.valueOrNull == null
                        ? null
                        : 'Pull down to check again once more are added.',
                    icon: Icons.home_repair_service_rounded,
                  ),
                  builder: (context, services) =>
                      _ServiceList(services: _filtered(services)),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (category == null) return content;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.ink,
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: SafeArea(child: content),
    );
  }
}

class _ServiceListHeader extends StatelessWidget {
  const _ServiceListHeader({
    required this.search,
    required this.query,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSearch,
    required this.onClear,
    required this.onSelectCategory,
  });
  final TextEditingController search;
  final String query;
  final List<Category> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final ValueChanged<String?> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All services',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.9,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Find the right care for your home',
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
                  Icons.grid_view_rounded,
                  color: AppTheme.ink,
                  size: 25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _ServiceSearch(
            search: search,
            query: query,
            onSearch: onSearch,
            onClear: onClear,
            padded: false,
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 39,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = index == 0 ? null : categories[index - 1];
                  final selected = selectedCategoryId == category?.id;
                  return _CategoryChip(
                    label: category?.name ?? 'All',
                    selected: selected,
                    onTap: () => onSelectCategory(category?.id),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceSearch extends StatelessWidget {
  const _ServiceSearch({
    required this.search,
    required this.query,
    required this.onSearch,
    required this.onClear,
    this.padded = true,
  });
  final TextEditingController search;
  final String query;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padded
          ? const EdgeInsets.fromLTRB(18, 12, 18, 0)
          : EdgeInsets.zero,
      child: TextField(
        controller: search,
        onChanged: onSearch,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search services',
          hintStyle: const TextStyle(color: AppTheme.muted, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.ink),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          filled: true,
          fillColor: const Color(0xFFF8F8F7),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFEDEDEB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: AppTheme.washbinYellow,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFDF72) : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 17),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? const Color(0xFFFFDF72) : AppTheme.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: AppTheme.ink,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceList extends StatelessWidget {
  const _ServiceList({required this.services});
  final List<Service> services;

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const AppEmptyView(
            title: 'No matching services',
            message: 'Try another search or category.',
            icon: Icons.search_off_rounded,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 120),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: services.length + 1,
      separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 13 : 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            children: [
              const Expanded(
                child: Text(
                  'Available services',
                  style: TextStyle(
                    color: AppTheme.ink,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Text(
                '${services.length} ${services.length == 1 ? 'service' : 'services'}',
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );
        }
        final service = services[index - 1];
        return ServiceCard(
          service: service,
          onTap: () =>
              Navigator.of(context).push(AppRouter.serviceDetail(service)),
        );
      },
    );
  }
}
