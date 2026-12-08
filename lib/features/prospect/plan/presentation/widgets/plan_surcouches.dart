import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_colors.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_radius.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_spacing.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_text_styles.dart';

/// Éléments fixes posés sur le plan (ils ne zooment pas avec lui) : nom de la cité, nord,
/// recentrage et barre d'échelle.

const _ombre = [BoxShadow(color: Color(0x1F0F172A), blurRadius: 10, offset: Offset(0, 3))];

/// Pastille « nom de la cité · N lots ».
class PastilleCite extends StatelessWidget {
  final String nom;
  final int nombreLots;

  const PastilleCite({super.key, required this.nom, required this.nombreLots});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 230),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + AppSpacing.xxs, vertical: AppSpacing.xs + AppSpacing.xxs),
      decoration: const BoxDecoration(color: AppColors.surface, borderRadius: AppRadius.radiusRound, boxShadow: _ombre),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.holiday_village_outlined, size: 16, color: AppColors.primaryOcre),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
          Flexible(
            child: Text(
              nom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.label.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
            ),
          ),
          Text(' · $nombreLots lots', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// Bouton rond du plan (nord, recentrer…).
class BoutonPlan extends StatelessWidget {
  final Widget child;
  final String tooltip;
  final VoidCallback? onPressed;

  const BoutonPlan({super.key, required this.child, required this.tooltip, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: _ombre),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Flèche du nord (le plan est dessiné nord en haut, comme dans le Studio).
class BoussoleNord extends StatelessWidget {
  const BoussoleNord({super.key});

  @override
  Widget build(BuildContext context) {
    return BoutonPlan(
      tooltip: 'Nord',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.navigation_rounded, size: 18, color: AppColors.primaryBlueAnthracite),
          Text('N', style: AppTextStyles.bodySmall.copyWith(fontSize: 9, height: 1, fontWeight: FontWeight.w900, color: AppColors.primaryBlueAnthracite)),
        ],
      ),
    );
  }
}

/// Barre d'échelle qui suit le zoom : choisit une longueur « ronde » (5, 10, 20, 50 m…).
class EchellePlan extends StatelessWidget {
  final TransformationController controller;

  /// Unités du plan par mètre réel.
  final double pixelsParMetre;

  const EchellePlan({super.key, required this.controller, required this.pixelsParMetre});

  static const _longueurs = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pxEcranParMetre = pixelsParMetre * controller.value.getMaxScaleOnAxis();
        if (pxEcranParMetre <= 0) return const SizedBox.shrink();
        final metres = _longueurs.firstWhere((m) => m * pxEcranParMetre >= 56, orElse: () => _longueurs.last);
        final largeur = math.min(140.0, metres * pxEcranParMetre);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs + AppSpacing.xxs),
          decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.92), borderRadius: AppRadius.radiusSm, boxShadow: _ombre),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$metres m', style: AppTextStyles.bodySmall.copyWith(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: AppSpacing.xxs),
              SizedBox(width: largeur, height: 6, child: const CustomPaint(painter: _BarreEchelle())),
            ],
          ),
        );
      },
    );
  }
}

class _BarreEchelle extends CustomPainter {
  const _BarreEchelle();

  @override
  void paint(Canvas canvas, Size size) {
    final moitie = size.width / 2;
    final plein = Paint()..color = AppColors.primaryBlueAnthracite;
    canvas.drawRect(Rect.fromLTWH(0, 0, moitie, size.height), plein);
    canvas.drawRect(Rect.fromLTWH(moitie, 0, moitie, size.height), Paint()..color = AppColors.surface);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.primaryBlueAnthracite,
    );
  }

  @override
  bool shouldRepaint(covariant _BarreEchelle oldDelegate) => false;
}
