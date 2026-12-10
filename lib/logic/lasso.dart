// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:ui';

import '../models/stroke.dart';
import '../utils/geometry_utils.dart';

// Geometría pura de la selección con lazo (extraída de CanvasController).

/// Calcula los límites del polígono del lazo.
Rect polygonBounds(List<Offset> polygon) {
  if (polygon.isEmpty) return Rect.zero;
  var left = double.infinity, top = double.infinity;
  var right = double.negativeInfinity, bottom = double.negativeInfinity;
  for (final p in polygon) {
    if (p.dx < left) left = p.dx;
    if (p.dy < top) top = p.dy;
    if (p.dx > right) right = p.dx;
    if (p.dy > bottom) bottom = p.dy;
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// Parte del trazo (0 a 1) que cae dentro del lazo, medida por **longitud**:
/// el lápiz manda más puntos donde va despacio, y una recta enderezada solo
/// tiene dos.
double lassoCoverage(Stroke stroke, List<Offset> lassoPolygon, Rect lassoBounds) {
  final pts = stroke.points;
  if (pts.isEmpty || !stroke.paintBounds.overlaps(lassoBounds)) return 0;
  final length = pathLength(pts);
  if (length < 1) return pointInPolygon(pts.first.offset, lassoPolygon) ? 1 : 0; // un punto
  const samples = 32;
  var inside = 0, i = 1;
  var walked = 0.0; // longitud hasta pts[i - 1]
  for (var k = 0; k < samples; k++) {
    final target = length * (k + 0.5) / samples;
    var segment = (pts[i].offset - pts[i - 1].offset).distance;
    while (walked + segment < target && i < pts.length - 1) {
      walked += segment;
      i++;
      segment = (pts[i].offset - pts[i - 1].offset).distance;
    }
    final t = segment == 0 ? 0.0 : ((target - walked) / segment).clamp(0.0, 1.0);
    if (pointInPolygon(Offset.lerp(pts[i - 1].offset, pts[i].offset, t)!, lassoPolygon)) inside++;
  }
  return inside / samples;
}

/// Trazos que elige un lazo: los que tienen al menos la mitad dentro. Así un
/// renglón no arrastra el rabo de la «g» de arriba. Si ninguno llega, los
/// tocados de refilón (un lazo rápido sobre una raya larga).
List<Stroke> strokesInLasso(Iterable<Stroke> strokes, List<Offset> lassoPolygon) {
  final bounds = polygonBounds(lassoPolygon);
  final covered = [for (final s in strokes) (s, lassoCoverage(s, lassoPolygon, bounds))];
  for (final least in const [0.5, 0.01]) {
    final hit = [for (final (s, c) in covered) if (c >= least) s];
    if (hit.isNotEmpty) return hit;
  }
  return [];
}
