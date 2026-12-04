// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math' as math;
import 'dart:ui';

/// Tachar para borrar: un garabato en zigzag sobre la escritura la borra
/// (como en GoodNotes o Samsung Notes). Geometría pura, testeada.
abstract final class Scribble {
  /// ¿Es [pts] un tachón? Va y vuelve al menos 4 veces a lo largo de su eje
  /// mayor, y cada pasada cruza casi todo el ancho (la escritura cursiva
  /// también va y vuelve, pero con bucles pequeños).
  static bool isScribble(List<Offset> pts) {
    if (pts.length < 12) return false;
    var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
    for (final p in pts) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
    final w = maxX - minX, h = maxY - minY;
    final extent = math.max(w, h);
    if (extent < 12) return false;
    final horizontal = w >= h;
    double along(Offset p) => horizontal ? p.dx : p.dy;
    // Puntos de giro con histéresis (ignora el temblor).
    final hysteresis = extent * 0.08;
    final turns = <double>[along(pts.first)];
    var dir = 0;
    var extreme = along(pts.first);
    for (final p in pts.skip(1)) {
      final v = along(p);
      if (dir >= 0 && v > extreme) {
        extreme = v;
        dir = 1;
      } else if (dir <= 0 && v < extreme) {
        extreme = v;
        dir = -1;
      } else if ((v - extreme).abs() > hysteresis) {
        turns.add(extreme);
        dir = -dir;
        extreme = v;
      }
    }
    turns.add(extreme);
    var wide = 0;
    for (var i = 1; i < turns.length; i++) {
      if ((turns[i] - turns[i - 1]).abs() >= extent * 0.5) wide++;
    }
    return wide >= 4;
  }

  /// Índices de los trazos que el tachón cubre: la mayoría de sus puntos
  /// cae dentro del recuadro del tachón y no son mucho más grandes que él.
  static List<int> covered(List<Offset> scribble, List<List<Offset>> strokes) {
    final box = _bounds(scribble);
    final area = box.width * box.height;
    final zone = box.inflate(math.max(box.width, box.height) * 0.06);
    final out = <int>[];
    for (var i = 0; i < strokes.length; i++) {
      final s = strokes[i];
      if (s.isEmpty) continue;
      final b = _bounds(s);
      if (!b.overlaps(zone) || b.width * b.height > area * 3 + 1) continue;
      final inside = s.where(zone.contains).length;
      if (inside >= s.length * 0.6) out.add(i);
    }
    return out;
  }

  static Rect _bounds(List<Offset> pts) {
    var r = Rect.fromLTWH(pts.first.dx, pts.first.dy, 0, 0);
    for (final p in pts) {
      r = r.expandToInclude(Rect.fromLTWH(p.dx, p.dy, 0, 0));
    }
    return r;
  }
}
