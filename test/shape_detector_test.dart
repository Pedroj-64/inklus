// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/shape_detector.dart';
import 'package:inklus/models/stroke.dart';

/// Recorre un polígono a mano alzada (con un pequeño temblor).
List<StrokePoint> polygon(List<Offset> vertices, {int perSide = 20}) {
  final rnd = Random(7);
  final pts = <StrokePoint>[];
  for (var i = 0; i < vertices.length; i++) {
    final a = vertices[i], b = vertices[(i + 1) % vertices.length];
    for (var k = 0; k < perSide; k++) {
      final p = Offset.lerp(a, b, k / perSide)!;
      pts.add(StrokePoint(p.dx + rnd.nextDouble() * 2, p.dy + rnd.nextDouble() * 2, 0.5));
    }
  }
  pts.add(StrokePoint(vertices.first.dx, vertices.first.dy, 0.5));
  return pts;
}

void main() {
  test('rectángulo: la figura queda CERRADA (4 lados)', () {
    final shape = ShapeDetector.detect(polygon(const [
      Offset(0, 0), Offset(300, 0), Offset(300, 200), Offset(0, 200),
    ]));
    expect(shape?.type, ShapeType.rectangle);
    final pts = shape!.normalizedPoints;
    expect(pts.first.offset, pts.last.offset, reason: 'antes faltaba el 4º lado');
    expect(pts.length, greaterThan(20), reason: 'lados densificados');
  });

  test('óvalo alargado se mantiene como elipse (no círculo)', () {
    final pts = [
      for (var i = 0; i <= 60; i++)
        StrokePoint(200 + cos(i / 60 * 2 * pi) * 200, 100 + sin(i / 60 * 2 * pi) * 80, 0.5),
    ];
    final shape = ShapeDetector.detect(pts);
    expect(shape?.type, ShapeType.circle);
    final xs = shape!.normalizedPoints.map((p) => p.x);
    final ys = shape.normalizedPoints.map((p) => p.y);
    final w = xs.reduce(max) - xs.reduce(min);
    final h = ys.reduce(max) - ys.reduce(min);
    expect(w / h, greaterThan(2), reason: 'conserva la proporción dibujada');
  });

  test('triángulo', () {
    final shape = ShapeDetector.detect(polygon(const [
      Offset(150, 0), Offset(300, 260), Offset(0, 260),
    ], perSide: 25));
    expect(shape?.type, ShapeType.triangle);
    expect(shape!.normalizedPoints.first.offset, shape.normalizedPoints.last.offset);
  });

  test('triángulo rectángulo NO se vuelve rectángulo', () {
    for (final v in const [
      [Offset(0, 0), Offset(300, 0), Offset(0, 250)],
      [Offset(0, 0), Offset(300, 250), Offset(0, 250)],
      [Offset(300, 0), Offset(300, 250), Offset(0, 250)],
    ]) {
      expect(ShapeDetector.detect(polygon(v, perSide: 25))?.type, ShapeType.triangle);
    }
  });

  /// Recta a mano alzada de (0,0) a (to) que ondula ±[wobble] (un temblor
  /// de baja frecuencia, como el de una mano real).
  List<StrokePoint> wobblyLine(Offset to, double wobble) {
    final dir = to / to.distance;
    final normal = Offset(-dir.dy, dir.dx);
    return [
      for (var i = 0; i <= 40; i++)
        StrokePoint.fromOffset(
            to * (i / 40) + normal * (sin(i / 40 * 2 * pi) * wobble), 0.5),
    ];
  }

  test('resaltador: una raya temblorosa se endereza y queda horizontal', () {
    // 400 px con ±60 px de ondulación: el lapicero no la aceptaría, el marcador sí.
    final pts = wobblyLine(const Offset(400, 12), 60);
    expect(ShapeDetector.detect(pts), isNull);
    final shape = ShapeDetector.detect(pts, lineOnly: true);
    expect(shape?.type, ShapeType.line);
    expect(shape!.normalizedPoints.length, 2);
    expect(shape.normalizedPoints.last.y, shape.normalizedPoints.first.y,
        reason: 'casi horizontal → horizontal exacta');
  });

  test('resaltador: nunca devuelve figuras (solo rectas)', () {
    final pts = polygon(const [
      Offset(0, 0), Offset(300, 0), Offset(300, 200), Offset(0, 200),
    ]);
    expect(ShapeDetector.detect(pts, lineOnly: true), isNull);
  });

  test('una diagonal real NO se fuerza a un eje', () {
    final shape = ShapeDetector.detect(wobblyLine(const Offset(300, 300), 2));
    expect(shape?.type, ShapeType.line);
    final a = shape!.normalizedPoints.first, b = shape.normalizedPoints.last;
    expect((b.x - a.x).abs(), greaterThan(250));
    expect((b.y - a.y).abs(), greaterThan(250));
  });

  List<Offset> turned(List<Offset> v, double a) =>
      [for (final p in v) Offset(p.dx * cos(a) - p.dy * sin(a), p.dx * sin(a) + p.dy * cos(a))];
  const rect = [Offset(0, 0), Offset(300, 0), Offset(300, 180), Offset(0, 180)];

  test('rectángulo inclinado conserva su giro; casi derecho, se endereza', () {
    final tilted = ShapeDetector.detect(polygon(turned(rect, 0.5)))!;
    expect(tilted.type, ShapeType.rectangle);
    final side = tilted.normalizedPoints[6].offset - tilted.normalizedPoints.first.offset;
    final off = (side.direction - 0.5) / (pi / 2);
    expect((off - off.round()).abs(), lessThan(0.05));

    final straight = ShapeDetector.detect(polygon(turned(rect, 0.08)))!;
    expect(straight.type, ShapeType.rectangle);
    expect({for (final p in straight.normalizedPoints) p.y.round()}.length, lessThan(20));
    expect((straight.normalizedPoints[6].y - straight.normalizedPoints.first.y).abs(), lessThan(0.01));
  });

  test('empezar a mitad de un lado no estropea la figura', () {
    final pts = polygon(rect);
    final mid = [...pts.sublist(10, pts.length - 1), ...pts.sublist(0, 11)];
    expect(ShapeDetector.detect(mid)?.type, ShapeType.rectangle);
  });

  test('casi cuadrado → cuadrado; rombo y hexágono → polígono; óvalo inclinado → óvalo', () {
    final sq = ShapeDetector.detect(polygon(const [Offset(0, 0), Offset(200, 0), Offset(200, 190), Offset(0, 190)]))!;
    final xs = sq.normalizedPoints.map((p) => p.x), ys = sq.normalizedPoints.map((p) => p.y);
    expect(xs.reduce(max) - xs.reduce(min), closeTo(ys.reduce(max) - ys.reduce(min), 0.01));

    const diamond = [Offset(100, 0), Offset(180, 150), Offset(100, 300), Offset(20, 150)];
    expect(ShapeDetector.detect(polygon(diamond))?.type, ShapeType.polygon);
    final hexagon = [for (var i = 0; i < 6; i++) Offset.fromDirection(i * pi / 3, 150)];
    expect(ShapeDetector.detect(polygon(hexagon))?.type, ShapeType.polygon);

    final oval = turned([for (var i = 0; i <= 80; i++) Offset(cos(i * pi / 40) * 200, sin(i * pi / 40) * 80)], 0.6);
    expect(ShapeDetector.detect([for (final p in oval) StrokePoint.fromOffset(p, 0.5)])?.type, ShapeType.circle);
  });

  List<StrokePoint> path(List<Offset> v) => (polygon(v)..removeRange((v.length - 1) * 20, v.length * 20 + 1));

  test('flecha de un trazo: se reconoce y lleva su punta en los puntos', () {
    final shape = ShapeDetector.detect(path(const [
      Offset(0, 0), Offset(300, 0), Offset(260, 30), Offset(300, 0), Offset(260, -30),
    ]));
    expect(shape?.type, ShapeType.arrow);
    expect(shape!.normalizedPoints.map((p) => p.y).reduce(max), greaterThan(10));
    expect(shape.normalizedPoints.map((p) => p.y).reduce(min), lessThan(-10));
  });

  test('curva y ejes: solo si se piden', () {
    final arc = [for (var i = 0; i <= 40; i++) StrokePoint(i * 8.0, 200 - pow(i - 20, 2) * 0.5, 0.5)];
    expect(ShapeDetector.detect(arc), isNull);
    expect(ShapeDetector.detect(arc, open: true)?.type, ShapeType.curve);
    final axes = ShapeDetector.detect(path(const [Offset(0, 0), Offset(0, 200), Offset(250, 200)]), open: true);
    expect(axes?.type, ShapeType.curve);
  });

  test('un garabato no se convierte en nada', () {
    final rnd = Random(3);
    final pts = <StrokePoint>[
      for (var i = 0; i < 80; i++)
        StrokePoint(i * 2 + rnd.nextDouble() * 60, 100 + sin(i * 0.9) * 50 + rnd.nextDouble() * 20, 0.5),
    ];
    expect(ShapeDetector.detect(pts, open: true), isNull);
  });

  test('seguir ajustando sin levantar el lápiz', () {
    const line = DetectedShape(ShapeType.line, [StrokePoint(0, 0, .5), StrokePoint(100, 0, .5)]);
    expect(line.follow(const Offset(100, 0), const Offset(50, 80)).last.offset, const Offset(50, 80));
    final sq = ShapeDetector.detect(polygon(rect))!;
    final big = sq.follow(const Offset(300, 180), const Offset(450, 270));
    double w(List<StrokePoint> p) => p.map((e) => e.x).reduce(max) - p.map((e) => e.x).reduce(min);
    expect(w(big) / w(sq.normalizedPoints), closeTo(2, 0.1));
  });
}
