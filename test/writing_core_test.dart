// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/logic/canvas_controller.dart';
import 'package:inklus/logic/stroke_engine.dart';
import 'package:inklus/models/stroke.dart';
import 'package:inklus/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Núcleo de la escritura: lo que el lápiz hace en el papel tiene que quedar.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late CanvasController c;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('inklus_core_');
    c = CanvasController(StorageService(baseDir: tmp))..setHapticEnabled(false);
  });

  tearDown(() async {
    await c.flush();
    c.dispose();
    tmp.deleteSync(recursive: true);
  });

  Rect boundsOf(Stroke s) => StrokeEngine.pathFor(s).getBounds();

  for (final tool in [ToolType.pen, ToolType.pencil, ToolType.calligraphy, ToolType.brush, ToolType.highlighter]) {
    test('un toque deja un punto redondo del grosor de la pluma ($tool)', () {
      c.setTool(tool);
      c.beginStroke(const Offset(10, 10), 0.5, tool: tool);
      c.endStroke();
      expect(c.page.strokes, hasLength(1));
      final b = boundsOf(c.page.strokes.single);
      expect(b.center.dx, closeTo(10, 0.5));
      expect(b.center.dy, closeTo(10, 0.5));
      expect(b.width, closeTo(b.height, 0.2));
      expect(b.width, greaterThan(c.page.strokes.single.size * 0.5));
      c.undo();
      expect(c.page.strokes, isEmpty);
    });
  }

  test('el punto sobrevive a guardar y abrir, y el borrador lo alcanza', () {
    c.beginStroke(Offset.zero, 0.5, tool: ToolType.pen);
    c.endStroke();
    final s = Stroke.fromJson(c.page.strokes.single.toJson());
    expect(boundsOf(s).width, greaterThan(1));
    c.beginStroke(Offset.zero, 0.5, tool: ToolType.eraser);
    c.endStroke();
    expect(c.page.strokes, isEmpty);
  });

  test('la tinta llega hasta donde se levantó el lápiz', () {
    c.beginStroke(Offset.zero, 0.5, tool: ToolType.pen);
    for (var i = 1; i <= 5; i++) {
      c.addStrokePoint(Offset(i * 20, 0), 0.5);
    }
    c.endStroke();
    expect(boundsOf(c.page.strokes.single).right, greaterThanOrEqualTo(100));
  });

  test('presión 0 al apoyar (lápices que tardan en informar) no hace un manchón', () {
    c.beginStroke(Offset.zero, 0, tool: ToolType.pencil);
    c.addStrokePoint(const Offset(5, 0), 0.1);
    c.addStrokePoint(const Offset(10, 0), 0.12);
    c.addStrokePoint(const Offset(15, 0), 0); // y al levantar
    c.endStroke();
    final p = [for (final p in c.page.strokes.single.points) p.pressure];
    expect(p, [0.1, 0.1, 0.12, 0.12]);
  });

  test('sin presión (dedo, ratón) sigue siendo media y constante', () {
    c.beginStroke(Offset.zero, 0, tool: ToolType.pen);
    c.addStrokePoint(const Offset(5, 0), 0);
    c.endStroke();
    expect(c.page.strokes.single.points.map((p) => p.pressure).toSet(), {0.5});
  });

  test('el temblor del digitalizador en reposo no acumula puntos', () {
    c.beginStroke(Offset.zero, 0.5, tool: ToolType.pen);
    for (var i = 0; i < 500; i++) {
      c.addStrokePoint(Offset(i.isEven ? 0.05 : 0, 0), 0.5);
    }
    c.addStrokePoint(const Offset(30, 0), 0.5);
    c.endStroke();
    expect(c.page.strokes.single.points.length, lessThan(5));
    expect(c.page.strokes.single.points.last.x, 30);
  });

  test('la herramienta anterior y la vibración se recuerdan', () async {
    c.setTool(ToolType.lasso);
    expect(c.previousTool, ToolType.pen);
    final other = CanvasController(StorageService(baseDir: tmp));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(other.hapticEnabled, isFalse);
    other.dispose();
  });
}
