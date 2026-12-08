import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/plan_masse.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/widgets/plan_lot_shape.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/presentation/widgets/plan_palette.dart';

/// Dessin du plan de la cité, de bas en haut :
/// terrain délimité → fond importé (voirie, espaces verts…) → éléments du Studio → lots → limite.
class PlanMassePainter extends CustomPainter {
  final List<PlanLotShape> lots;
  final List<PlanElement> elements;

  /// Zone du plan affichée (repère des géométries).
  final Rect bounds;

  /// Limite de la cité ; null = pas de terrain dessiné.
  final Rect? contour;

  /// Fond importé déjà converti (repère des géométries).
  final ui.Picture? fond;
  final int? selectedLotId;
  final LotFamille? filtre;
  final bool showLabels;
  final bool transparentBackground;

  PlanMassePainter({
    required this.lots,
    required this.elements,
    required this.bounds,
    this.contour,
    this.fond,
    this.selectedLotId,
    this.filtre,
    this.showLabels = true,
    this.transparentBackground = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!transparentBackground) {
      canvas.drawRect(Offset.zero & size, Paint()..color = PlanPalette.page);
    }
    canvas.save();
    canvas.translate(-bounds.left, -bounds.top);

    final terrain = contour == null ? null : RRect.fromRectAndRadius(contour!, Radius.circular(_rayon(contour!)));
    if (terrain != null) _paintTerrain(canvas, terrain);

    if (fond != null) {
      // Le fond est découpé à la limite : titres et marges du fichier d'origine ne débordent pas.
      canvas.save();
      if (terrain != null) canvas.clipRRect(terrain);
      canvas.drawPicture(fond!);
      canvas.restore();
    }

    final tries = [...elements]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    for (final e in tries) {
      // Un espace vert importé est déjà dessiné (avec ses arbres) dans le fond : on ne le recouvre pas.
      if (e.type == 'ESPACE_VERT' && !(e.importe && fond != null)) _paintGreen(canvas, e);
    }
    for (final e in tries) {
      if (e.isRoute) _paintRoad(canvas, e);
    }
    for (final s in lots) {
      _paintLot(canvas, s);
    }
    for (final e in tries) {
      if (e.type != 'ESPACE_VERT' && !e.isRoute) _paintPoi(canvas, e);
    }
    final selection = lots.where((s) => s.lot.id == selectedLotId);
    if (selection.isNotEmpty) _paintSelection(canvas, selection.first);

    if (terrain != null) _paintLimite(canvas, terrain);
    canvas.restore();
  }

  double _rayon(Rect r) => (math.min(r.width, r.height) * 0.035).clamp(8.0, 28.0);

  /// Une seule ombre douce, sous le terrain (et non sous chaque lot : trop coûteux au zoom).
  void _paintTerrain(Canvas canvas, RRect terrain) {
    final flou = (terrain.width * 0.012).clamp(4.0, 16.0);
    canvas.drawRRect(
      terrain.shift(Offset(0, flou * 0.6)),
      Paint()
        ..color = PlanPalette.ombreTerrain
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, flou),
    );
    canvas.drawRRect(terrain, Paint()..color = PlanPalette.terrain);
  }

  void _paintLimite(Canvas canvas, RRect terrain) {
    final epaisseur = (terrain.width * 0.003).clamp(1.5, 4.0);
    _dashed(
      canvas,
      Path()..addRRect(terrain),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = epaisseur
        ..color = PlanPalette.limite.withValues(alpha: 0.75),
      dash: epaisseur * 6,
      gap: epaisseur * 3.5,
    );
  }

  void _paintGreen(Canvas canvas, PlanElement e) {
    final g = e.geometry;
    if (g.points.length < 3) return;
    final path = Path()..addPolygon(g.points, true);
    canvas.drawPath(path, Paint()..color = PlanPalette.espaceVert);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = PlanPalette.espaceVertBord,
    );
  }

  void _paintRoad(Canvas canvas, PlanElement e) {
    final g = e.geometry;
    if (g.points.length < 2) return;
    final path = Path()..moveTo(g.points.first.dx, g.points.first.dy);
    for (final p in g.points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final goudron = e.type == 'ROUTE_GOUDRONNEE';
    final paint = Paint()
      ..color = goudron ? PlanPalette.routeGoudronnee : PlanPalette.routeTerre
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (goudron) {
      canvas.drawPath(path, paint);
    } else {
      _dashed(canvas, path, paint..strokeCap = StrokeCap.butt, dash: 10, gap: 8);
    }
  }

  void _paintPoi(Canvas canvas, PlanElement e) {
    final g = e.geometry;
    final c = g.isPoint ? g.points.first : g.centroid;
    canvas.drawCircle(c, 18, Paint()..color = PlanPalette.equipementFond);
    canvas.drawCircle(
      c,
      18,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = PlanPalette.equipementTrait,
    );
    _icon(canvas, _poiIcon(e.type), c, 20, PlanPalette.equipementTrait);
    if (showLabels && (e.nom ?? '').trim().isNotEmpty) {
      _text(canvas, e.nom!.trim(), c.translate(0, 32), 15, PlanPalette.equipementTrait, maxWidth: 160);
    }
  }

  static IconData _poiIcon(String type) {
    switch (type) {
      case 'MOSQUEE':
        return Icons.mosque_outlined;
      case 'EGLISE':
        return Icons.church_outlined;
      case 'ECOLE':
        return Icons.school_outlined;
      case 'MARCHE':
        return Icons.storefront_outlined;
      case 'COMMERCE':
        return Icons.shopping_bag_outlined;
      case 'EQUIPEMENT_PUBLIC':
        return Icons.local_hospital_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  void _paintLot(Canvas canvas, PlanLotShape s) {
    final actif = filtre == null || s.famille == filtre;
    final path = Path()..addPolygon(s.geometry.points, true);
    final b = s.geometry.bounds;
    final cote = math.min(b.width, b.height);

    canvas.drawPath(path, Paint()..color = couleurFamille(s.famille).withValues(alpha: actif ? 1 : 0.18));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (cote * 0.04).clamp(0.8, 2.0)
        ..strokeJoin = StrokeJoin.round
        ..color = PlanPalette.lotBord.withValues(alpha: actif ? 1 : 0.5),
    );

    if (showLabels && actif && cote >= 14) {
      // Texte clair sur les couleurs foncées, sombre sur l'orange « réservé ».
      final couleur = s.famille == LotFamille.reserve ? PlanPalette.texteSombre : PlanPalette.texteClair;
      _text(canvas, s.etiquette, s.geometry.centroid, math.min(18.0, cote * 0.36), couleur,
          maxWidth: b.width, heavy: true);
    }
  }

  /// Lot sélectionné : halo orange au-dessus des voisins, pour rester visible même entouré.
  void _paintSelection(Canvas canvas, PlanLotShape s) {
    final path = Path()..addPolygon(s.geometry.points, true);
    final cote = math.min(s.geometry.bounds.width, s.geometry.bounds.height);
    final trait = (cote * 0.09).clamp(2.0, 5.0);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = trait * 2.6
        ..strokeJoin = StrokeJoin.round
        ..color = PlanPalette.selection.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = trait
        ..strokeJoin = StrokeJoin.round
        ..color = PlanPalette.selection,
    );
  }

  void _icon(Canvas canvas, IconData icon, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontSize: size, fontFamily: icon.fontFamily, package: icon.fontPackage, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _text(Canvas canvas, String text, Offset center, double size, Color color,
      {double? maxWidth, bool heavy = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, color: color, fontWeight: heavy ? FontWeight.w900 : FontWeight.w800),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? 200);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _dashed(Canvas canvas, Path path, Paint paint, {required double dash, required double gap}) {
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant PlanMassePainter old) =>
      old.lots != lots ||
      old.elements != elements ||
      old.selectedLotId != selectedLotId ||
      old.filtre != filtre ||
      old.bounds != bounds ||
      old.contour != contour ||
      old.fond != fond ||
      old.showLabels != showLabels;
}
