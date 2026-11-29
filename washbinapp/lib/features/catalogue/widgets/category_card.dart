import 'package:flutter/material.dart';
import 'package:washbinapp/core/theme/app_theme.dart';
import 'package:washbinapp/features/catalogue/domain/category.dart';

/// One tile in the "What do you need?" grid.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = _iconFor(category);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 13, 10, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.line),
            boxShadow: [
              BoxShadow(
                color: AppTheme.ink.withValues(alpha: 0.035),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppTheme.softYellow,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: AppTheme.accentInk, size: 29),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                category.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.25,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(Category category) {
    final value = '${category.slug} ${category.name}'.toLowerCase();

    if (value.contains('laundry') || value.contains('wash')) {
      return Icons.local_laundry_service_rounded;
    }
    if (value.contains('cook') || value.contains('kitchen')) {
      return Icons.soup_kitchen_rounded;
    }
    if (value.contains('plumb')) {
      return Icons.plumbing_rounded;
    }
    if (value.contains('electric')) {
      return Icons.electrical_services_rounded;
    }
    if (value.contains('pest')) {
      return Icons.pest_control_rounded;
    }
    if (value.contains('beauty') || value.contains('salon')) {
      return Icons.spa_rounded;
    }
    if (value.contains('appliance') || value.contains('repair')) {
      return Icons.home_repair_service_rounded;
    }
    if (value.contains('clean')) {
      return Icons.cleaning_services_rounded;
    }

    return Icons.home_rounded;
  }
}
