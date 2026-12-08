import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/apercu_plan.dart';
import 'package:flutter_mobile_prospect_agent/features/prospect/plan/domain/contour_cite.dart';

void main() {
  group('lireApercuPlan', () {
    const apercu = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 720" data-px-per-m="2.5">'
        '<rect width="100%" height="100%" fill="#f7f5ef"/>'
        '<g id="fond-importe" opacity="0.9"><g transform="matrix(2 0 0 2 10 10)">'
        '<rect id="bg-espace-vert" x="0" y="0" width="40" height="20" fill="#a7d3a0"/>'
        '<g id="bg-ilot-A"><rect x="50" y="0" width="30" height="20"/></g>'
        '<text x="5" y="5">ÉCOLE</text></g></g>'
        '<polygon points="1,1 2,1 2,2" data-lot-id="7"/>'
        '<text x="1" y="1">12</text></svg>';

    test('extrait le fond importé seul, avec ses groupes imbriqués', () {
      final r = lireApercuPlan(apercu);
      final fond = r.fond!;
      expect(fond.largeur, 1200);
      expect(fond.hauteur, 720);
      expect(fond.svg, contains('bg-espace-vert'));
      expect(fond.svg, contains('bg-ilot-A'));
      expect(fond.svg, contains('ÉCOLE'));
      // Les lots et leurs numéros sont dessinés par le mobile : ils ne font pas partie du fond.
      expect(fond.svg, isNot(contains('data-lot-id')));
      expect(fond.svg, isNot(contains('>12<')));
      expect(fond.svg, endsWith('</g></svg>'));
    });

    test('lit l’échelle du plan', () {
      expect(lireApercuPlan(apercu).pixelsParMetre, 2.5);
    });

    test('plan sans fond importé : échelle seule', () {
      final r = lireApercuPlan('<svg viewBox="0 0 1200 720" data-px-per-m="8"><polygon points="0,0 1,0 1,1"/></svg>');
      expect(r.fond, isNull);
      expect(r.pixelsParMetre, 8);
    });

    test('aperçu absent ou tronqué', () {
      expect(lireApercuPlan(null).fond, isNull);
      expect(lireApercuPlan('').pixelsParMetre, isNull);
      expect(lireApercuPlan('<svg><g id="fond-importe"><g>').fond, isNull);
    });
  });

  group('contourCite', () {
    test('englobe toutes les formes avec une marge', () {
      final c = contourCite(const [Rect.fromLTWH(100, 100, 400, 200), Rect.fromLTWH(600, 150, 100, 100)])!;
      expect(c.left, lessThan(100));
      expect(c.right, greaterThan(700));
      expect(c.top, lessThan(100));
      expect(c.bottom, greaterThan(300));
    });

    test('null sans forme', () {
      expect(contourCite(const []), isNull);
    });
  });
}
