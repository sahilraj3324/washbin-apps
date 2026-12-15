import 'package:flutter/material.dart';
import 'package:washbinapp/core/widgets/remote_image.dart';
import 'package:washbinapp/features/catalogue/domain/service.dart';

/// Uses the service's uploaded image, then a local category photo if the
/// catalogue entry has none. Other services still get the normal icon fallback.
class ServiceImage extends StatelessWidget {
  const ServiceImage({
    super.key,
    required this.service,
    required this.width,
    required this.height,
    this.borderRadius = 18,
  });

  final Service service;
  final double width;
  final double height;
  final double borderRadius;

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
    final photo = service.imageUrl == null ? _fallbackPhoto : null;
    if (photo != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          photo,
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    }
    return RemoteImage(
      url: service.heroImageUrl,
      fallbackIcon: Icons.home_repair_service_outlined,
      width: width,
      height: height,
      borderRadius: borderRadius,
      iconSize: 36,
    );
  }
}
