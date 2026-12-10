// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math';
import 'dart:ui';

import '../models/stroke.dart';
import '../utils/geometry_utils.dart';

/// Se guarda por `name` en `Stroke.shapeType`: **no renombrar**.
enum ShapeType { line, rectangle, circle, arrow, triangle, polygon, curve }

/// Resultado de la detección de una forma en un trazo.
class DetectedShape {
  final ShapeType type;
  final List<StrokePoint> normalizedPoints;

  const DetectedShape(this.type, this.normalizedPoints);

  /// La figura ajustada sin levantar el lápiz, que estaba en [from] al
  /// aparecer y va por [to]. Las abiertas (línea, flecha, curva) giran y se
  /// estiran con su extremo; las cerradas crecen o encogen desde el centro.
  List<StrokePoint> follow(Offset from, Offset to) {
    final pts = normalizedPoints;
    switch (type) {
      case ShapeType.line:
        return _line(pts.first.offset, ShapeDetector.snapToAxis(pts.first.offset, to));
      case ShapeType.arrow:
        return _arrow(pts.first.offset, to);
      case ShapeType.curve:
        // Semejanza con el inicio fijo: el final va a donde está el lápiz.
        final a = pts.first.offset, u = pts.last.offset - a, v = to - a;
        final d = u.distanceSquared;
        if (d < 1) return pts;
        final re = (u.dx * v.dx + u.dy * v.dy) / d, im = (u.dx * v.dy - u.dy * v.dx) / d;
        return [
          for (final p in pts)
            StrokePoint(
              a.dx + (p.x - a.dx) * re - (p.y - a.dy) * im,
              a.dy + (p.x - a.dx) * im + (p.y - a.dy) * re,
              p.pressure,
            ),
        ];
      case ShapeType.rectangle || ShapeType.circle || ShapeType.triangle || ShapeType.polygon:
        final c = boundingBoxFromPoints(pts).center;
        final before = (from - c).distance;
        if (before < 1) return pts;
        final k = max(0.15, (to - c).distance / before);
        return [for (final p in pts) StrokePoint.fromOffset(c + (p.offset - c) * k, p.pressure)];
    }
  }
}

List<StrokePoint> _line(Offset a, Offset b) =>
    [StrokePoint.fromOffset(a, 0.5), StrokePoint.fromOffset(b, 0.5)];

/// Puntos a lo largo de una quebrada: `perfect_freehand` necesita varios por
/// lado para que las esquinas salgan nítidas y el grosor sea uniforme.
List<StrokePoint> _path(List<Offset> vertices, {int perSide = 12}) => [
      for (var i = 0; i < vertices.length - 1; i++)
        for (var k = 0; k < perSide; k++)
          StrokePoint.fromOffset(Offset.lerp(vertices[i], vertices[i + 1], k / perSide)!, 0.5),
      StrokePoint.fromOffset(vertices.last, 0.5),
    ];

List<StrokePoint> _closed(List<Offset> vertices) => _path([...vertices, vertices.first]);

/// Flecha de un solo trazo: asta y las dos aletas. Al ser puntos de verdad,
/// el borrador, el lazo y la exportación la tratan como cualquier trazo.
List<StrokePoint> _arrow(Offset a, Offset tip) {
  final v = tip - a;
  final len = v.distance;
  final head = (len * 0.22).clamp(10.0, 60.0);
  Offset wing(double turn) => tip + Offset.fromDirection(v.direction + pi + turn, head);
  return _path([a, tip, wing(0.5), tip, wing(-0.5)]);
}

/// Detecta si un trazo se aproxima a una forma geométrica simple y devuelve
/// la forma limpia; si no se parece a ninguna, null (el trazo se queda igual).
class ShapeDetector {
  const ShapeDetector._();

  static const _minPoints = 10;
  static const _minSide = 30.0;
  static const double _lineTolerance = 0.12; // 12% de la longitud
  static const double _highlighterLineTolerance = 0.2;
  static const double _axisSnap = 4 * pi / 180; // ±4° a horizontal/vertical
  static const double _highlighterAxisSnap = 8 * pi / 180;

  /// Con [lineOnly] (resaltador) solo se reconocen rectas: el marcador se usa
  /// para subrayar renglones y sale más tembloroso, así que tolera más.
  ///
  /// [open] añade curvas suaves y quebradas (parábolas, ejes). Solo cuando se
  /// pide a propósito (mantener, «Enderezar»): en modo «siempre» cambiaría la
  /// escritura normal.
  static DetectedShape? detect(List<StrokePoint> points, {bool lineOnly = false, bool open = false}) {
    if (points.length < _minPoints) return null;
    final pts = [for (final p in points) p.offset];
    final length = pathLength(points);

    final line = _detectLine(pts, length, lineOnly ? _highlighterLineTolerance : _lineTolerance,
        lineOnly ? _highlighterAxisSnap : _axisSnap);
    if (line != null || lineOnly) return line;
    final arrow = _detectArrow(pts);
    if (arrow != null) return arrow;

    if ((pts.first - pts.last).distance < length * 0.15) {
      final box = boundingBoxFromPoints(points);
      return box.shortestSide < _minSide ? null : _detectClosed(_resample(pts, 96), box);
    }
    return open ? _detectOpen(_resample(pts, 64), length) : null;
  }

  /// [end] ajustado a la horizontal o vertical de [start] si casi lo está.
  static Offset snapToAxis(Offset start, Offset end, [double snap = _axisSnap]) {
    final angle = (end - start).direction.abs(); // 0..π
    if (min(angle, pi - angle) < snap) return Offset(end.dx, start.dy);
    if ((angle - pi / 2).abs() < snap) return Offset(start.dx, end.dy);
    return end;
  }

  static DetectedShape? _detectLine(List<Offset> pts, double length, double tolerance, double snap) {
    final a = pts.first, b = pts.last;
    if (!_isStraight(pts, length, tolerance)) return null;
    // Casi horizontal → horizontal: subrayar sin que quede torcido.
    return DetectedShape(ShapeType.line, _line(a, snapToAxis(a, b, snap)));
  }

  static bool _isStraight(List<Offset> pts, double length, double tolerance) {
    final a = pts.first, b = pts.last;
    final direct = (b - a).distance;
    if (direct < _minSide || length > direct * (1 + tolerance)) return false;
    return pts.every((p) => _toSegment(p, a, b) <= direct * tolerance);
  }

  /// Asta recta y, al llegar a la punta, un trazo corto que vuelve atrás.
  static DetectedShape? _detectArrow(List<Offset> pts) {
    final a = pts.first;
    final reach = pts.map((p) => (p - a).distance).reduce(max);
    if (reach < _minSide * 1.5) return null;
    final tipAt = pts.indexWhere((p) => (p - a).distance >= reach * 0.97);
    final tip = pts[tipAt];
    final shaft = pts.sublist(0, tipAt + 1), head = pts.sublist(tipAt);
    if (shaft.length < 3 || !_isStraight(shaft, _length(shaft), _lineTolerance)) return null;
    final headLength = _length(head);
    if (headLength < reach * 0.12 || headLength > reach * 1.8) return null;
    if (head.any((p) => (p - tip).distance > reach * 0.5)) return null;
    // Las aletas se abren hacia los lados: si no, es una raya repasada.
    final dir = (tip - a) / reach;
    double side(Offset p) => (p - tip).dx * -dir.dy + (p - tip).dy * dir.dx;
    if (head.map((p) => side(p).abs()).reduce(max) < reach * 0.05) return null;
    return DetectedShape(ShapeType.arrow, _arrow(a, tip));
  }

  /// Figura cerrada: gana lo que mejor encaje, óvalo o polígono.
  static DetectedShape? _detectClosed(List<Offset> pts, Rect box) {
    final size = (box.width + box.height) / 4; // «radio» medio
    final ellipse = _fitEllipse(pts);
    final corners = _corners(pts, box);
    final polyError = corners == null
        ? double.infinity
        : pts.map((p) => _toOutline(p, corners)).reduce((a, b) => a + b) / pts.length / size;
    if (ellipse.error < 0.1 && ellipse.error <= polyError * 1.2) {
      return DetectedShape(ShapeType.circle, ellipse.points);
    }
    if (corners == null || polyError > 0.07) return null;
    final rect = corners.length == 4 ? _asRectangle(corners) : null;
    if (rect != null) return DetectedShape(ShapeType.rectangle, _closed(rect));
    return DetectedShape(
        corners.length == 3 ? ShapeType.triangle : ShapeType.polygon, _closed(_level(corners)));
  }

  /// Óvalo (también inclinado): prueba giros y se queda con el que mejor
  /// encaja; derecho si el giro no mejora de verdad.
  static ({double error, List<StrokePoint> points}) _fitEllipse(List<Offset> pts) {
    ({double error, double angle, Offset c, double rx, double ry}) fit(double angle) {
      final r = [for (final p in pts) _rotate(p, -angle)];
      final xs = r.map((p) => p.dx), ys = r.map((p) => p.dy);
      final l = xs.reduce(min), t = ys.reduce(min);
      final rx = (xs.reduce(max) - l) / 2, ry = (ys.reduce(max) - t) / 2;
      final c = Offset(l + rx, t + ry);
      var e = 0.0;
      for (final p in r) {
        final x = (p.dx - c.dx) / rx, y = (p.dy - c.dy) / ry;
        e += (sqrt(x * x + y * y) - 1).abs();
      }
      return (error: e / pts.length, angle: angle, c: _rotate(c, angle), rx: rx, ry: ry);
    }

    final upright = fit(0);
    var best = upright;
    for (var i = 1; i < 18; i++) {
      final f = fit(i * pi / 36);
      if (f.error < best.error) best = f;
    }
    if (best.error > upright.error * 0.7 || best.error > upright.error - 0.015) best = upright;
    // Casi redonda → círculo perfecto.
    final round = (best.rx - best.ry).abs() < max(best.rx, best.ry) * 0.12;
    final r = (best.rx + best.ry) / 2;
    return (
      error: best.error,
      points: [
        for (var i = 0; i <= 72; i++)
          StrokePoint.fromOffset(
              best.c +
                  _rotate(
                      Offset(cos(i * pi / 36) * (round ? r : best.rx), sin(i * pi / 36) * (round ? r : best.ry)),
                      best.angle),
              0.5),
      ],
    );
  }

  /// Vértices (3 a 8) de una figura cerrada, o null.
  static List<Offset>? _corners(List<Offset> pts, Rect box) {
    // Se empieza en el punto más alejado del centro: siempre es una esquina
    // (donde empezó el trazo puede ser la mitad de un lado).
    var start = 0;
    for (var i = 1; i < pts.length; i++) {
      if ((pts[i] - box.center).distance > (pts[start] - box.center).distance) start = i;
    }
    final loop = [...pts.sublist(start), ...pts.sublist(0, start), pts[start]];
    final diagonal = Offset(box.width, box.height).distance;
    final v = _simplify(loop, diagonal * 0.05)..removeLast();
    // Cerca del cierre quedan vértices casi repetidos: se funden.
    final gap = max(box.shortestSide * 0.2, diagonal * 0.08);
    for (var i = v.length - 1; i >= 0 && v.length > 3; i--) {
      final j = (i + 1) % v.length;
      if ((v[i] - v[j]).distance >= gap) continue;
      v[min(i, j)] = (v[i] + v[j]) / 2;
      v.removeAt(max(i, j));
    }
    // Y los que no doblan de verdad sobran.
    for (var i = v.length - 1; i >= 0 && v.length > 3; i--) {
      final a = v[(i - 1 + v.length) % v.length], b = v[(i + 1) % v.length];
      if (_turn(a, v[i % v.length], b) < pi / 9) v.removeAt(i);
    }
    return v.length < 3 || v.length > 8 ? null : v;
  }

  /// Rectángulo (derecho o inclinado) si las cuatro esquinas son casi rectas.
  static List<Offset>? _asRectangle(List<Offset> v) {
    for (var i = 0; i < 4; i++) {
      final turn = _turn(v[(i + 3) % 4], v[i], v[(i + 1) % 4]);
      if ((turn - pi / 2).abs() > pi / 10) return null; // ±18°
    }
    // Inclinación media de los lados, módulo 90° (se promedia ×4).
    var sum = Offset.zero;
    for (var i = 0; i < 4; i++) {
      final side = v[(i + 1) % 4] - v[i];
      sum += Offset.fromDirection(side.direction * 4, side.distance);
    }
    var angle = sum.direction / 4;
    if (angle.abs() < 8 * pi / 180) angle = 0;
    // Tamaño: lados opuestos promediados alrededor del centro.
    final c = (v[0] + v[1] + v[2] + v[3]) / 4;
    final r = [for (final p in v) _rotate(p - c, -angle)];
    var w = r.map((p) => p.dx.abs()).reduce((a, b) => a + b) / 4;
    var h = r.map((p) => p.dy.abs()).reduce((a, b) => a + b) / 4;
    if ((w - h).abs() < max(w, h) * 0.08) w = h = (w + h) / 2; // cuadrado
    return [
      for (final (x, y) in [(-w, -h), (w, -h), (w, h), (-w, h)]) c + _rotate(Offset(x, y), angle),
    ];
  }

  /// Endereza un polígono si su lado más largo es casi horizontal o vertical.
  static List<Offset> _level(List<Offset> v) {
    var a = v[0], b = v[1];
    for (var i = 1; i < v.length; i++) {
      final n = v[(i + 1) % v.length];
      if ((n - v[i]).distance > (b - a).distance) (a, b) = (v[i], n);
    }
    final side = (b - a).direction;
    final off = side - (side / (pi / 2)).round() * (pi / 2);
    if (off.abs() > 6 * pi / 180) return v;
    return [for (final p in v) a + _rotate(p - a, -off)];
  }

  /// Curva suave (parábola, arco) o quebrada (ejes, ángulo).
  static DetectedShape? _detectOpen(List<Offset> pts, double length) {
    if (length < 120) return null;
    final a = pts.first, b = pts.last;
    // Bézier cuadrática por los extremos: el control sale por mínimos cuadrados
    // y cada punto se reasigna a su sitio más cercano de la curva, unas vueltas.
    var ts = [for (var i = 0; i < pts.length; i++) i / (pts.length - 1)];
    var curve = <Offset>[];
    for (var round = 0; round < 12; round++) {
      var num = Offset.zero;
      var den = 0.0;
      for (var i = 0; i < pts.length; i++) {
        final t = ts[i], k = 2 * t * (1 - t);
        num += (pts[i] - a * ((1 - t) * (1 - t)) - b * (t * t)) * k;
        den += k * k;
      }
      if (den == 0) return null;
      final c = num / den;
      curve = [for (var i = 0; i <= 64; i++) a * pow(1 - i / 64, 2).toDouble() + c * (i / 32 * (1 - i / 64)) + b * pow(i / 64, 2).toDouble()];
      ts = [
        for (final p in pts)
          [for (var i = 0; i <= 64; i++) i].reduce((m, i) => (curve[i] - p).distance < (curve[m] - p).distance ? i : m) / 64,
      ];
    }
    final curveError = pts.map((p) => _toOutline(p, curve, closed: false)).reduce(max) / length;
    final v = _simplify(pts, length * 0.035);
    final bends = [for (var i = 1; i < v.length - 1; i++) _turn(v[i - 1], v[i], v[i + 1])];
    final lineError = pts.map((p) => _toOutline(p, v, closed: false)).reduce(max) / length;
    if (v.length >= 3 && v.length <= 5 && bends.every((t) => t > pi / 5) && lineError < curveError * 0.7) {
      return DetectedShape(ShapeType.curve, _path(v));
    }
    if (curveError > 0.035) return null;
    return DetectedShape(ShapeType.curve, [for (final p in curve) StrokePoint.fromOffset(p, 0.5)]);
  }

  // ---- Geometría ----

  static Offset _rotate(Offset p, double a) =>
      Offset(p.dx * cos(a) - p.dy * sin(a), p.dx * sin(a) + p.dy * cos(a));

  static double _length(List<Offset> pts) {
    var d = 0.0;
    for (var i = 1; i < pts.length; i++) {
      d += (pts[i] - pts[i - 1]).distance;
    }
    return d;
  }

  /// Cuánto cambia de dirección el camino a→b→c (0 = sigue recto).
  static double _turn(Offset a, Offset b, Offset c) {
    final d = ((c - b).direction - (b - a).direction).abs();
    return d > pi ? 2 * pi - d : d;
  }

  static double _toSegment(Offset p, Offset a, Offset b) {
    final v = b - a;
    final t = v.distanceSquared == 0
        ? 0.0
        : (((p - a).dx * v.dx + (p - a).dy * v.dy) / v.distanceSquared).clamp(0.0, 1.0);
    return (p - a - v * t).distance;
  }

  static double _toOutline(Offset p, List<Offset> v, {bool closed = true}) => [
        for (var i = closed ? 0 : 1; i < v.length; i++) _toSegment(p, v[(i - 1 + v.length) % v.length], v[i]),
      ].reduce(min);

  /// [n] puntos a la misma distancia: el lápiz manda más donde va despacio y
  /// eso no debe pesar en el ajuste.
  static List<Offset> _resample(List<Offset> pts, int n) {
    final step = _length(pts) / (n - 1);
    final out = [pts.first];
    var carry = 0.0;
    for (var i = 1; i < pts.length; i++) {
      final seg = (pts[i] - pts[i - 1]).distance;
      var at = step - carry;
      while (seg > 0 && at <= seg && out.length < n - 1) {
        out.add(Offset.lerp(pts[i - 1], pts[i], at / seg)!);
        at += step;
      }
      carry = (carry + seg) % step;
    }
    return out..add(pts.last);
  }

  /// Ramer–Douglas–Peucker.
  static List<Offset> _simplify(List<Offset> pts, double epsilon) {
    if (pts.length < 3) return List.of(pts);
    var at = 0;
    var far = 0.0;
    for (var i = 1; i < pts.length - 1; i++) {
      final d = _toSegment(pts[i], pts.first, pts.last);
      if (d > far) (far, at) = (d, i);
    }
    if (far <= epsilon) return [pts.first, pts.last];
    return [
      ..._simplify(pts.sublist(0, at + 1), epsilon)..removeLast(),
      ..._simplify(pts.sublist(at), epsilon),
    ];
  }
}
