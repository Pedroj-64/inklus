// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:flutter/widgets.dart' show Offset, Rect;
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/constants.dart';
import 'package:inklus/logic/canvas_controller.dart';
import 'package:inklus/models/image_item.dart';
import 'package:inklus/models/stroke.dart';
import 'package:inklus/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  late CanvasController c;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('inklus_lasso_');
    c = CanvasController(StorageService(baseDir: tmp))
      ..setHapticEnabled(false)
      ..setShapeMode(ShapeMode.off);
  });

  tearDown(() async {
    await c.flush();
    c.dispose();
    tmp.deleteSync(recursive: true);
  });

  void draw(List<Offset> pts, {ToolType tool = ToolType.pen}) {
    c.beginStroke(pts.first, 0.5, tool: tool);
    for (var i = 1; i < pts.length; i++) {
      for (var k = 1; k <= 15; k++) {
        c.addStrokePoint(Offset.lerp(pts[i - 1], pts[i], k / 15)!, 0.5);
      }
    }
    c.endStroke();
  }

  void lasso(Rect r) {
    c.setTool(ToolType.lasso);
    draw([r.topLeft, r.topRight, r.bottomRight, r.bottomLeft], tool: ToolType.lasso);
  }

  test('el lazo no arrastra un trazo que solo asoma', () {
    draw(const [Offset(0, 50), Offset(100, 50)]); // dentro
    draw(const [Offset(50, -200), Offset(50, 10)]); // asoma por arriba
    lasso(const Rect.fromLTRB(-20, 0, 120, 100));
    expect(c.selectedStrokes.map((s) => s.id), [c.page.strokes.first.id]);
  });

  test('un lazo que solo cruza una raya larga la coge', () {
    draw(const [Offset(-500, 0), Offset(500, 0)]);
    lasso(const Rect.fromLTRB(-20, -20, 20, 20));
    expect(c.selectedStrokes, hasLength(1));
  });

  test('sigue en el lazo tras seleccionar; un toque elige y en vacío suelta', () {
    draw(const [Offset(0, 0), Offset(100, 0)]);
    lasso(const Rect.fromLTRB(-20, -20, 120, 20));
    expect(c.tool, ToolType.lasso);
    draw(const [Offset(300, 300)], tool: ToolType.lasso);
    expect(c.hasLassoSelection, isFalse);
    draw(const [Offset(50, 2)], tool: ToolType.lasso);
    expect(c.selectedStrokes, hasLength(1));
    c.setTool(ToolType.pen);
    expect(c.hasLassoSelection, isFalse, reason: 'al volver a escribir no queda una selección colgada');
  });

  test('rectángulo y filtro: solo imágenes', () {
    draw(const [Offset(0, 0), Offset(50, 0)]);
    c.addImage(ImageItem(id: 'i', localPath: '/x.png', x: 20, y: 20, width: 30, height: 30));
    c
      ..setLassoRect(true)
      ..toggleLassoTarget(LassoTarget.ink)
      ..toggleLassoTarget(LassoTarget.text)
      ..toggleLassoTarget(LassoTarget.images); // no puede quedarse sin nada
    expect(c.lassoTargets, {LassoTarget.images});
    c.setTool(ToolType.lasso);
    draw(const [Offset(-50, -50), Offset(100, 100)], tool: ToolType.lasso);
    expect(c.selectedStrokes, isEmpty);
    expect(c.selectedImages, hasLength(1));
  });

  const box = [Offset(0, 0), Offset(200, 0), Offset(200, 120), Offset(0, 120), Offset(0, 2)];

  test('enderezar la selección: una acción, y deshacer la devuelve', () {
    draw(box);
    final before = c.page.strokes.single;
    c.selectAll();
    expect(c.straightenSelection(), 1);
    expect(c.page.strokes.single.shapeType, 'rectangle');
    expect(c.straightenSelection(), 0, reason: 'ya es una figura');
    c.undo();
    expect(c.page.strokes.single, same(before));
  });

  testWidgets('mantener: aparece la figura, se ajusta sin soltar y deshacer recupera la tinta', (tester) async {
    c.setShapeMode(ShapeMode.hold);
    c.beginStroke(box.first, 0.5, tool: ToolType.pen);
    for (var i = 1; i < box.length; i++) {
      for (var k = 1; k <= 15; k++) {
        c.addStrokePoint(Offset.lerp(box[i - 1], box[i], k / 15)!, 0.5);
      }
    }
    await tester.pump(CanvasController.holdToShapeDelay);
    final w = c.activeStroke!.pointBounds.width;
    c.addStrokePoint(box.last + const Offset(1, 1), 0.5);
    expect(c.activeStroke!.copyWith().pointBounds.width, closeTo(w, 0.01), reason: 'temblor: no cambia');
    c.addStrokePoint(const Offset(-100, -58), 0.5);
    c.endStroke();
    final shape = c.page.strokes.single;
    expect(shape.shapeType, 'rectangle');
    expect(shape.pointBounds.width, greaterThan(w * 1.5));
    c.undo();
    expect(c.page.strokes.single.shapeType, isNull);
    expect(c.page.strokes.single.pointBounds.width, closeTo(200, 1));
    c.undo();
    expect(c.page.strokes, isEmpty);
    c
      ..redo()
      ..redo();
    expect(c.page.strokes.single.shapeType, 'rectangle');
    await tester.runAsync(c.flush);
  });
}
