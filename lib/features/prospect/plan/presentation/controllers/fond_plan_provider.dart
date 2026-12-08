import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/apercu_plan.dart';

/// Fond importé converti une seule fois en image vectorielle, puis redessiné à chaque zoom sans
/// nouvelle analyse du SVG. Null si le fond n'a pas pu être lu : le plan s'affiche alors sans lui.
final fondPlanPictureProvider =
    FutureProvider.autoDispose.family<ui.Picture?, FondPlan>((ref, fond) async {
  try {
    final info = await vg.loadPicture(SvgStringLoader(fond.svg), null);
    ref.onDispose(info.picture.dispose);
    return info.picture;
  } catch (_) {
    return null;
  }
});
