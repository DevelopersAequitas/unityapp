import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/app_color.dart';

class CircleIconConfig {
  final IconData icon;
  final String? assetPath;
  final Color tintColor;
  final Color bgTint;

  const CircleIconConfig({
    required this.icon,
    this.assetPath,
    required this.tintColor,
    required this.bgTint,
  });

  Widget buildIcon({required double size, required Color color}) {
    final path = assetPath;
    if (path != null) {
      return SvgPicture.asset(path, width: size, height: size);
    }
    return Icon(icon, size: size, color: color);
  }
}

class CircleIconHelper {
  CircleIconHelper._();

  static CircleIconConfig getCategoryConfig(String? name, String? key) {
    final lower = '${name ?? ''} ${key ?? ''}'.toLowerCase();

    if (lower.contains('agricultur') ||
        lower.contains('agrotech') ||
        lower.contains('agri-tech') ||
        lower.contains('food')) {
      return const CircleIconConfig(
        icon: Icons.agriculture_outlined,
        assetPath: 'assets/icons-svg/circle_agriculture_food_agrotech_2d.svg',
        tintColor: AppColor.primaryBlue,
        bgTint: Color(0xFFEFF6FF),
      );
    }
    if (lower.contains('manufactur') || lower.contains('engineer')) {
      return const CircleIconConfig(
        icon: Icons.precision_manufacturing_outlined,
        assetPath: 'assets/icons-svg/circle_manufacturing_engineering_2d.svg',
        tintColor: Color(0xFFE11D48),
        bgTint: Color(0xFFFFF1F2),
      );
    }
    if (lower.contains('family business')) {
      return const CircleIconConfig(
        icon: Icons.family_restroom_rounded,
        assetPath: 'assets/icons-svg/circle_family_business_2d.svg',
        tintColor: AppColor.primaryBlue,
        bgTint: Color(0xFFEFF6FF),
      );
    }
    if (lower.contains('leadership') || lower.contains('transformation')) {
      return const CircleIconConfig(
        icon: Icons.trending_up_rounded,
        assetPath: 'assets/icons-svg/circle_leadership_transformation_2d.svg',
        tintColor: AppColor.primaryBlue,
        bgTint: Color(0xFFEFF6FF),
      );
    }
    if (lower.contains('young entrepreneur')) {
      return const CircleIconConfig(
        icon: Icons.lightbulb_outline_rounded,
        assetPath: 'assets/icons-svg/circle_young_entrepreneurs_2d.svg',
        tintColor: AppColor.primaryBlue,
        bgTint: Color(0xFFEFF6FF),
      );
    }
    if (lower.contains('real estate') ||
        lower.contains('construction') ||
        lower.contains('infra')) {
      return const CircleIconConfig(
        icon: Icons.domain_outlined,
        assetPath:
            'assets/icons-svg/circle_real_estate_construction_infra_2d.svg',
        tintColor: Color(0xFF8B5CF6),
        bgTint: Color(0xFFF5F3FF),
      );
    }
    if (lower.contains('tech') ||
        lower.contains('digital') ||
        lower.contains('it &') ||
        lower.contains('software')) {
      return const CircleIconConfig(
        icon: Icons.computer_rounded,
        assetPath: 'assets/icons-svg/circle_tech_digital_it_2d.svg',
        tintColor: AppColor.primaryBlue,
        bgTint: Color(0xFFEFF6FF),
      );
    }
    if (lower.contains('health') ||
        lower.contains('wellness') ||
        lower.contains('life sci') ||
        lower.contains('medical') ||
        lower.contains('medicine') ||
        lower.contains('med-tech')) {
      return const CircleIconConfig(
        icon: Icons.spa_outlined,
        assetPath:
            'assets/icons-svg/circle_health_wellness_life_sciences_2d.svg',
        tintColor: Color(0xFF10B981),
        bgTint: Color(0xFFECFDF5),
      );
    }
    if (lower.contains('educat') ||
        lower.contains('train') ||
        lower.contains('skill')) {
      return const CircleIconConfig(
        icon: Icons.school_outlined,
        assetPath: 'assets/icons-svg/circle_education_training_skills_2d.svg',
        tintColor: Color(0xFF6366F1),
        bgTint: Color(0xFFEEF2FF),
      );
    }
    if (lower.contains('event') ||
        lower.contains('fashion') ||
        lower.contains('lifestyle')) {
      return const CircleIconConfig(
        icon: Icons.diamond_outlined,
        assetPath: 'assets/icons-svg/circle_events_fashion_lifestyle_2d.svg',
        tintColor: Color(0xFFD946EF),
        bgTint: Color(0xFFFDF4FF),
      );
    }
    if (lower.contains('csr') ||
        lower.contains('ngo') ||
        lower.contains('nation')) {
      return const CircleIconConfig(
        icon: Icons.favorite_rounded,
        assetPath: 'assets/icons-svg/circle_csr_ngo_nation_building_2d.svg',
        tintColor: Color(0xFFF43F5E),
        bgTint: Color(0xFFFFF1F2),
      );
    }
    if (lower.contains('franchise') || lower.contains('licens')) {
      return const CircleIconConfig(
        icon: Icons.storefront_outlined,
        assetPath: 'assets/icons-svg/circle_franchise_licensing_2d.svg',
        tintColor: Color(0xFFF59E0B),
        bgTint: Color(0xFFFFFBEB),
      );
    }
    if (lower.contains('sustain') ||
        lower.contains('esg') ||
        lower.contains('green')) {
      return const CircleIconConfig(
        icon: Icons.eco_outlined,
        assetPath: 'assets/icons-svg/circle_sustainability_esg_green_2d.svg',
        tintColor: Color(0xFF22C55E),
        bgTint: Color(0xFFF0FDF4),
      );
    }
    if (lower.contains('import') ||
        lower.contains('export') ||
        lower.contains('trade')) {
      return const CircleIconConfig(
        icon: Icons.public_rounded,
        assetPath: 'assets/icons-svg/circle_import_export_global_trade_2d.svg',
        tintColor: Color(0xFF0EA5E9),
        bgTint: Color(0xFFF0F9FF),
      );
    }
    if (lower.contains('startup') || lower.contains('founder')) {
      return const CircleIconConfig(
        icon: Icons.rocket_launch_rounded,
        assetPath: 'assets/icons-svg/circle_startups_founders_2d.svg',
        tintColor: Color(0xFFE11D48),
        bgTint: Color(0xFFFFF1F2),
      );
    }
    if (lower.contains('ipo') ||
        (lower.contains('sme') && !lower.contains('msme'))) {
      return const CircleIconConfig(
        icon: Icons.bar_chart_rounded,
        assetPath: 'assets/icons-svg/circle_ipo_sme_growth_2d.svg',
        tintColor: Color(0xFF8B5CF6),
        bgTint: Color(0xFFF5F3FF),
      );
    }
    if (lower.contains('investor') ||
        lower.contains('capital') ||
        lower.contains('finance')) {
      return const CircleIconConfig(
        icon: Icons.monetization_on_outlined,
        assetPath: 'assets/icons-svg/circle_investors_capital_finance_2d.svg',
        tintColor: Color(0xFFF59E0B),
        bgTint: Color(0xFFFFFBEB),
      );
    }
    if (lower.contains('global') ||
        lower.contains('cross-border') ||
        lower.contains('expansion')) {
      return const CircleIconConfig(
        icon: Icons.explore_outlined,
        assetPath:
            'assets/icons-svg/circle_global_cross_border_expansion_2d.svg',
        tintColor: Color(0xFF06B6D4),
        bgTint: Color(0xFFECFEFF),
      );
    }
    if (lower.contains('msme') || lower.contains('entrepreneur')) {
      return const CircleIconConfig(
        icon: Icons.store_rounded,
        assetPath: 'assets/icons-svg/circle_msme_entrepreneurs_2d.svg',
        tintColor: Color(0xFFEC4899),
        bgTint: Color(0xFFFDF2F8),
      );
    }

    return const CircleIconConfig(
      icon: Icons.bubble_chart_outlined,
      tintColor: AppColor.primaryBlue,
      bgTint: Color(0xFFEFF6FF),
    );
  }
}
