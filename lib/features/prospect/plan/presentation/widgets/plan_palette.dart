import 'package:flutter/material.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_colors.dart';

/// Couleurs propres au dessin du plan de masse (cohérentes avec le Studio web).
/// Les couleurs de statut des lots restent celles du thème (`AppColors.lot*`).
abstract final class PlanPalette {
  /// Autour de la cité.
  static const page = AppColors.backgroundOffWhite;

  /// Terrain de la cité, sous la voirie et les lots.
  static const terrain = Color(0xFFFCFBF7);
  static const ombreTerrain = Color(0x261A2B4C);

  /// Limite de la cité (trait pointillé).
  static const limite = AppColors.primaryBlueAnthracite;

  static const espaceVert = Color(0xFFA9C59A);
  static const espaceVertBord = AppColors.brandGreen;
  static const routeGoudronnee = Color(0xFF334155);
  static const routeTerre = Color(0xFFA9773F);
  static const equipementFond = AppColors.white;
  static const equipementTrait = AppColors.primaryBlueAnthracite;

  static const lotBord = AppColors.white;
  static const selection = AppColors.primaryOcre;
  static const texteClair = AppColors.white;
  static const texteSombre = AppColors.primaryBlueAnthracite;
}
