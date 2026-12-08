import 'package:flutter_mobile_prospect_agent/features/prospect/catalogue/domain/lot_programme.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/plan_masse.dart';

/// Lot + sa géométrie déjà décodée.
class PlanLotShape {
  final LotProgramme lot;
  final PlanGeometry geometry;
  const PlanLotShape(this.lot, this.geometry);

  LotFamille get famille => familleDeStatut(lot.statut);

  /// « L 104 » à partir du numéro de lot.
  String get etiquette {
    final n = (lot.numeroLot ?? '').trim().replaceFirst(RegExp(r'^Lot\s*N°\s*', caseSensitive: false), '');
    if (n.isEmpty) return 'L ${lot.id}';
    return 'L $n';
  }
}

List<PlanLotShape> lotsAvecGeometrie(List<LotProgramme> lots) {
  final out = <PlanLotShape>[];
  for (final l in lots) {
    final g = PlanGeometry.parse(l.geometryJson);
    if (g != null && g.isPolygon) out.add(PlanLotShape(l, g));
  }
  return out;
}
