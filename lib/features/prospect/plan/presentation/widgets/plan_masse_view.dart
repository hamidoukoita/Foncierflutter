import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_colors.dart';
import 'package:flutter_mobile_prospect_agent/core/theme/app_spacing.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/catalogue/domain/lot_programme.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/apercu_plan.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/contour_cite.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/plan_masse.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/controllers/fond_plan_provider.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/widgets/plan_lot_shape.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/widgets/plan_masse_painter.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/widgets/plan_surcouches.dart';

export 'plan_lot_shape.dart';
export 'plan_masse_painter.dart';

/// Limite de la cité et zone à afficher (limite + une marge pour l'ombre et le trait).
({Rect? contour, Rect zone}) _cadrage(List<PlanLotShape> lots, List<PlanElement> elements, double marge) {
  final contour = contourCite([
    for (final l in lots) l.geometry.bounds,
    for (final e in elements) e.geometry.bounds,
  ]);
  final zone = (contour ?? const Rect.fromLTWH(0, 0, 100, 100)).inflate(marge);
  return (contour: contour, zone: zone);
}

/// Fond importé converti, ou null tant qu'il charge (le plan s'affiche déjà sans lui).
ui.Picture? _fondPret(WidgetRef ref, FondPlan? fond) =>
    fond == null ? null : ref.watch(fondPlanPictureProvider(fond)).valueOrNull;

/// Plan de masse interactif : zoom / déplacement, lots colorés par statut, tap pour sélectionner.
class PlanMasseView extends ConsumerStatefulWidget {
  final List<PlanLotShape> lots;
  final List<PlanElement> elements;
  final int? selectedLotId;

  /// Fond importé par la société (voirie, espaces verts, équipements…).
  final FondPlan? fond;

  /// Unités du plan par mètre réel, pour la barre d'échelle (masquée si inconnue).
  final double? pixelsParMetre;

  /// Nom affiché en haut à gauche du plan.
  final String? nomCite;

  /// null = tous ; sinon seuls les lots de cette famille restent actifs (les autres sont estompés).
  final LotFamille? filtre;
  final ValueChanged<LotProgramme?> onLotTap;

  const PlanMasseView({
    super.key,
    required this.lots,
    required this.elements,
    required this.onLotTap,
    this.selectedLotId,
    this.filtre,
    this.fond,
    this.pixelsParMetre,
    this.nomCite,
  });

  @override
  ConsumerState<PlanMasseView> createState() => _PlanMasseViewState();
}

class _PlanMasseViewState extends ConsumerState<PlanMasseView> {
  final TransformationController _controller = TransformationController();
  (Size, Rect)? _cadreAjuste;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Matrix4 _ajustement(Size viewport, Rect zone) {
    final scale = math.min(viewport.width / zone.width, viewport.height / zone.height);
    final dx = (viewport.width - zone.width * scale) / 2;
    final dy = (viewport.height - zone.height * scale) / 2;
    return Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  void _ajusterSiBesoin(Size viewport, Rect zone) {
    if (_cadreAjuste == (viewport, zone)) return;
    final premierAffichage = _cadreAjuste == null;
    _cadreAjuste = (viewport, zone);
    if (premierAffichage) {
      // Rien n'écoute encore le zoom : on peut cadrer tout de suite.
      _controller.value = _ajustement(viewport, zone);
    } else {
      // La barre d'échelle écoute le zoom : on ne la notifie pas en pleine mise en page.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = _ajustement(viewport, zone);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cadrage = _cadrage(widget.lots, widget.elements, 28);
    final zone = cadrage.zone;
    final fond = _fondPret(ref, widget.fond);

    return LayoutBuilder(
      builder: (context, c) {
        final viewport = Size(c.maxWidth, c.maxHeight.isFinite ? c.maxHeight : c.maxWidth);
        _ajusterSiBesoin(viewport, zone);
        final ppm = widget.pixelsParMetre;

        return Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: InteractiveViewer(
                  transformationController: _controller,
                  constrained: false,
                  minScale: 0.2,
                  maxScale: 12,
                  boundaryMargin: const EdgeInsets.all(400),
                  child: GestureDetector(
                    onTapUp: (d) => widget.onLotTap(_lotTouche(d.localPosition + zone.topLeft)),
                    child: CustomPaint(
                      size: zone.size,
                      painter: PlanMassePainter(
                        lots: widget.lots,
                        elements: widget.elements,
                        bounds: zone,
                        contour: cadrage.contour,
                        fond: fond,
                        selectedLotId: widget.selectedLotId,
                        filtre: widget.filtre,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if ((widget.nomCite ?? '').trim().isNotEmpty)
              Positioned(
                left: AppSpacing.sm + AppSpacing.xxs,
                top: AppSpacing.sm + AppSpacing.xxs,
                right: 64,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PastilleCite(nom: widget.nomCite!.trim(), nombreLots: widget.lots.length),
                ),
              ),
            Positioned(
              right: AppSpacing.sm + AppSpacing.xxs,
              top: AppSpacing.sm + AppSpacing.xxs,
              child: Column(
                children: [
                  const BoussoleNord(),
                  const SizedBox(height: AppSpacing.sm),
                  BoutonPlan(
                    tooltip: 'Recentrer le plan',
                    onPressed: () => _controller.value = _ajustement(viewport, zone),
                    child: const Icon(Icons.center_focus_strong_outlined, size: 20, color: AppColors.primaryBlueAnthracite),
                  ),
                ],
              ),
            ),
            if (ppm != null)
              Positioned(
                left: AppSpacing.sm + AppSpacing.xxs,
                bottom: AppSpacing.sm + AppSpacing.xxs,
                child: EchellePlan(controller: _controller, pixelsParMetre: ppm),
              ),
          ],
        );
      },
    );
  }

  LotProgramme? _lotTouche(Offset p) {
    for (final s in widget.lots.reversed) {
      if (widget.filtre != null && s.famille != widget.filtre) continue;
      if (s.geometry.contains(p)) return s.lot;
    }
    return null;
  }
}

/// Aperçu non interactif (fiche cité, vignette de lot).
class PlanMiniature extends ConsumerWidget {
  final List<PlanLotShape> lots;
  final List<PlanElement> elements;
  final FondPlan? fond;
  final int? highlightLotId;
  final bool showLabels;

  const PlanMiniature({
    super.key,
    required this.lots,
    this.elements = const [],
    this.fond,
    this.highlightLotId,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cadrage = _cadrage(lots, elements, 12);
    return IgnorePointer(
      child: FittedBox(
        fit: BoxFit.contain,
        child: CustomPaint(
          size: cadrage.zone.size,
          painter: PlanMassePainter(
            lots: lots,
            elements: elements,
            bounds: cadrage.zone,
            contour: cadrage.contour,
            fond: _fondPret(ref, fond),
            selectedLotId: highlightLotId,
            showLabels: showLabels,
            transparentBackground: true,
          ),
        ),
      ),
    );
  }
}
