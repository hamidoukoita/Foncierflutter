/// Lecture de l'aperçu SVG que le Studio web enregistre avec chaque plan de masse (champ `plan`).
///
/// L'aperçu contient, dans cet ordre : un fond uni, le **fond importé** (groupe `fond-importe` :
/// voirie, espaces verts, équipements, noms d'îlots… issus du fichier SVG de la société),
/// les éléments du Studio, puis les lots et leurs numéros. Le mobile dessine lui-même les lots
/// (pour les rendre touchables) : seul le fond importé et l'échelle sont repris ici.
library;

/// Fond importé, prêt à être rendu : un SVG autonome dans le repère du plan (mêmes coordonnées
/// que les géométries des lots).
class FondPlan {
  final String svg;
  final double largeur;
  final double hauteur;

  const FondPlan({required this.svg, required this.largeur, required this.hauteur});

  @override
  bool operator ==(Object other) => other is FondPlan && other.svg == svg;

  @override
  int get hashCode => svg.hashCode;
}

class ApercuPlan {
  final FondPlan? fond;

  /// Échelle du plan : unités du dessin par mètre réel (null si inconnue).
  final double? pixelsParMetre;

  const ApercuPlan({this.fond, this.pixelsParMetre});

  static const vide = ApercuPlan();
}

final _echelle = RegExp(r'data-px-per-m="([\d.]+)"');
final _viewBox = RegExp(r'viewBox="\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)\s*"');
final _debutFond = RegExp(r'<g\b[^>]*\bid="fond-importe"');
final _baliseGroupe = RegExp(r'<(/?)g\b[^>]*?(/?)>');

ApercuPlan lireApercuPlan(String? apercu) {
  if (apercu == null || apercu.trim().isEmpty) return ApercuPlan.vide;

  final ppm = double.tryParse(_echelle.firstMatch(apercu)?.group(1) ?? '');
  final pixelsParMetre = ppm != null && ppm > 0 ? ppm : null;

  final debut = _debutFond.firstMatch(apercu)?.start;
  if (debut == null) return ApercuPlan(pixelsParMetre: pixelsParMetre);

  // Fin du groupe : on compte les <g> imbriqués jusqu'à revenir au niveau de départ.
  var profondeur = 0;
  int? fin;
  for (final m in _baliseGroupe.allMatches(apercu, debut)) {
    if (m.group(1) == '/') {
      profondeur--;
      if (profondeur == 0) {
        fin = m.end;
        break;
      }
    } else if (m.group(2) != '/') {
      profondeur++;
    }
  }
  if (fin == null) return ApercuPlan(pixelsParMetre: pixelsParMetre);

  final vb = _viewBox.firstMatch(apercu);
  final largeur = double.tryParse(vb?.group(1) ?? '') ?? 1200;
  final hauteur = double.tryParse(vb?.group(2) ?? '') ?? 720;
  final groupe = apercu.substring(debut, fin);
  final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $largeur $hauteur" '
      'width="$largeur" height="$hauteur">$groupe</svg>';

  return ApercuPlan(
    fond: FondPlan(svg: svg, largeur: largeur, hauteur: hauteur),
    pixelsParMetre: pixelsParMetre,
  );
}
