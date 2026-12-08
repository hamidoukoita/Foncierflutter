import 'dart:math' as math;
import 'dart:ui';

/// Limite de la cité : le rectangle qui englobe tous les lots et éléments du plan, élargi d'une
/// marge proportionnelle à la taille de la cité (la voirie périphérique se trouve dans cette marge).
/// Null si le plan ne contient encore aucune forme.
Rect? contourCite(Iterable<Rect> emprises) {
  Rect? union;
  for (final r in emprises) {
    union = union == null ? r : union.expandToInclude(r);
  }
  if (union == null) return null;
  final marge = (math.max(union.width, union.height) * 0.05).clamp(16.0, 80.0);
  return union.inflate(marge);
}
