import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/scribble.dart';
import 'package:inklus/logic/stroke_engine.dart';
import 'package:inklus/models/stroke.dart';

List<Offset> _zigzag(double x0, double x1, double y, int passes) => [
      for (var k = 0; k <= passes * 10; k++)
        Offset(
          (k ~/ 10).isEven ? x0 + (x1 - x0) * (k % 10) / 10 : x1 - (x1 - x0) * (k % 10) / 10,
          y + k * 0.3,
        ),
    ];

void main() {
  test('un zigzag es un tachón; escritura normal no', () {
    expect(Scribble.isScribble(_zigzag(0, 100, 0, 6)), isTrue);
    // Línea recta, círculo y cursiva con bucles pequeños.
    expect(Scribble.isScribble([for (var x = 0.0; x < 200; x += 5) Offset(x, 0)]), isFalse);
    expect(
        Scribble.isScribble([for (var a = 0.0; a < 6.3; a += 0.2) Offset(50 * math.cos(a), 50 * math.sin(a))]),
        isFalse);
    final loops = [
      for (var t = 0.0; t < 40; t += 0.2) Offset(t * 5 + 8 * math.cos(t * 2), 20 * math.sin(t * 2)),
    ];
    expect(Scribble.isScribble(loops), isFalse);
  });

  test('solo borra lo que está bajo el tachón', () {
    final word = [for (var x = 10.0; x < 90; x += 4) Offset(x, 5 + (x % 8))];
    final far = [for (var x = 300.0; x < 380; x += 4) Offset(x, 5)];
    final big = [for (var x = -500.0; x < 500; x += 10) Offset(x, 0)];
    expect(Scribble.covered(_zigzag(0, 100, 0, 6), [word, far, big]), [0]);
  });

  test('línea discontinua: varios trozos', () {
    final s = Stroke(
      id: 's',
      points: [for (var x = 0.0; x <= 100; x += 2) StrokePoint(x, 0, 0.5)],
      tool: ToolType.pen,
      colorValue: 0xFF000000,
      size: 3,
      dash: 'dash',
    );
    expect(StrokeEngine.outlinesFor(s).length, greaterThan(5));
    expect(Stroke.fromJson(s.toJson()).dash, 'dash');
    expect(StrokeEngine.outlinesFor(s.copyWith()).length, StrokeEngine.outlinesFor(s).length);
  });
}
