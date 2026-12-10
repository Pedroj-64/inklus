// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inklus/l10n/l10n.dart';
import 'package:inklus/logic/canvas_controller.dart';
import 'package:inklus/logic/pen_buttons.dart';
import 'package:inklus/logic/pen_presets.dart';
import 'package:inklus/models/stroke.dart';
import 'package:inklus/services/image_service.dart';
import 'package:inklus/services/pen_service.dart';
import 'package:inklus/services/storage_service.dart';
import 'package:inklus/ui/canvas/drawing_canvas.dart';
import 'package:inklus/ui/pen_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Botones del lápiz: lo que manda cada marca → gesto → acción elegida.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('gestos', () {
    late List<String> log;
    late DateTime now;
    late PenButtonDecoder d;
    var actions = const PenButtonActions();
    setUp(() {
      log = [];
      now = DateTime(2026);
      actions = const PenButtonActions();
      d = PenButtonDecoder(
        onGesture: (b, g) => log.add('${b.name}.${g.name}'),
        actionsFor: (_) => actions,
        clock: () => now,
      );
    });
    void press([PenButton b = PenButton.primary]) {
      d.key(b, down: true);
      d.key(b, down: false);
    }

    testWidgets('clic y doble clic', (tester) async {
      press();
      expect(log, isEmpty, reason: 'podría ser doble');
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(log, ['primary.click']);
      press();
      press();
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(log, ['primary.click', 'primary.doubleClick']);
    });

    testWidgets('sin doble clic asignado, el clic es inmediato', (tester) async {
      actions = const PenButtonActions(doubleClick: PenAction.none);
      press();
      expect(log, ['primary.click']);
    });

    testWidgets('escribir con el botón pulsado no es un clic', (tester) async {
      d.pointer({PenButton.primary});
      d.markUsed();
      d.pointer({PenButton.primary});
      d.pointer({});
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(log, isEmpty);
    });

    testWidgets('mantenerlo sin escribir tampoco', (tester) async {
      d.key(PenButton.primary, down: true);
      now = now.add(const Duration(seconds: 1));
      d.key(PenButton.primary, down: false);
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(log, isEmpty);
    });

    testWidgets('un botón que llega como tecla y como puntero cuenta una vez', (tester) async {
      d.key(PenButton.primary, down: true);
      d.pointer({PenButton.primary});
      d.key(PenButton.primary, down: false);
      d.pointer({});
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(log, ['primary.click']);
    });
  });

  group('marcas', () {
    late PenService pen;
    late List<PenAction> done;
    setUp(() {
      pen = PenService();
      done = [];
      pen.attach(done.add);
    });

    testWidgets('Huawei: doble toque = dos teclas 718 sin «soltar»', (tester) async {
      pen.onKey(718, 'M-Pencil Mouse', down: true);
      pen.onKey(718, 'M-Pencil Mouse', down: true);
      await tester.pump(PenButtonDecoder.doubleWindow);
      expect(done, [PenAction.eraser]);
      expect(pen.decoder.held, isEmpty, reason: 'no puede quedarse borrando');
    });

    testWidgets('Bluetooth de dos botones (Re Pág / Av Pág) y Android 14', (tester) async {
      for (final code in [92, 308]) {
        pen.onKey(code, 'Pen', down: true);
        expect(pen.decoder.held, {PenButton.primary});
        expect(pen.holdAction, PenAction.eraser);
        pen.onKey(code, 'Pen', down: false);
      }
      for (final code in [93, 309]) {
        pen.onKey(code, 'Pen', down: true);
        expect(pen.decoder.held, {PenButton.secondary});
        pen.onKey(code, 'Pen', down: false);
      }
      expect(pen.seen, {PenButton.primary, PenButton.secondary});
      await tester.pump(PenButtonDecoder.doubleWindow);
    });

    testWidgets('se puede enseñar un botón desconocido y se recuerda', (tester) async {
      // Creado aquí: lo asíncrono de setUp corre fuera del reloj del test.
      final pen = PenService()..attach(done.add);
      pen.learn(PenButton.secondary);
      pen.onKey(151, 'raro', down: true);
      pen.onKey(151, 'raro', down: false);
      expect(pen.isLearning, isFalse);
      pen.setAction(PenButton.secondary, PenGesture.click, PenAction.undo);
      pen.setAction(PenButton.secondary, PenGesture.doubleClick, PenAction.none);
      await tester.pump(const Duration(seconds: 1));

      final other = PenService()..attach(done.add);
      await tester.pump(const Duration(milliseconds: 10));
      other.onKey(151, 'raro', down: true);
      expect(other.decoder.held, {PenButton.secondary});
      other.onKey(151, 'raro', down: false);
      expect(done, [PenAction.undo]);
    });

    test('nombre: el comercial sí, el del digitalizador no', () {
      String? name(String n) => PenDevice(name: n).commercialName;
      expect(name('Lenovo Precision Pen 3'), 'Lenovo Precision Pen 3');
      expect(name('Xiaomi Smart Pen'), 'Xiaomi Smart Pen');
      expect(name('M-Pencil Mouse'), 'M-Pencil');
      expect(name('sec_e-pen'), isNull);
      expect(name('himax-pen'), isNull);
      expect(const PenDevice(name: '', maker: 'HUAWEI').brand, 'Huawei');
    });
  });

  test('presión normalizada al rango del dispositivo', () {
    double p(double v, double max) =>
        normalizedPressure(PointerMoveEvent(pressure: v, pressureMin: 0, pressureMax: max));
    expect(p(0.5, 1), 0.5);
    expect(p(2048, 4096), 0.5);
    expect(p(1.4, 1), 1);
    expect(p(0, 1), 0);
  });

  group('lienzo', () {
    late Directory tmp;
    late CanvasController c;
    setUp(() {
      PenService.instance
        ..resetAll()
        ..decoder.reset();
      tmp = Directory.systemTemp.createTempSync('inklus_pen_');
      c = CanvasController(StorageService(baseDir: tmp))..setHapticEnabled(false);
    });
    tearDown(() {
      c.dispose();
      tmp.deleteSync(recursive: true);
    });

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: DrawingCanvas(controller: c, imageService: ImageService())),
      ));
      await tester.pump();
    }

    Future<TestGesture> line(WidgetTester tester, double y, {int buttons = 0}) async {
      final g = await tester.startGesture(Offset(100, y),
          kind: PointerDeviceKind.stylus, buttons: kPrimaryButton | buttons);
      for (var i = 1; i <= 10; i++) {
        await g.moveTo(Offset(100 + i * 10, y));
      }
      return g;
    }

    for (final button in [kPrimaryStylusButton, kSecondaryStylusButton]) {
      testWidgets('botón $button mantenido: borra, y al soltarlo se sigue escribiendo', (tester) async {
        await pump(tester);
        await (await line(tester, 100)).up();
        expect(c.page.strokes, hasLength(1));
        await (await line(tester, 100, buttons: button)).up();
        expect(c.page.strokes, isEmpty);
        expect(c.tool, ToolType.pen);
        await (await line(tester, 100)).up();
        expect(c.page.strokes, hasLength(1));
        await tester.runAsync(c.flush);
      });
    }

    testWidgets('mantener se puede cambiar a «nada» (antes borraba siempre)', (tester) async {
      PenService.instance.setAction(PenButton.primary, PenGesture.hold, PenAction.none);
      await pump(tester);
      await (await line(tester, 100, buttons: kPrimaryStylusButton)).up();
      expect(c.page.strokes, hasLength(1));
      await tester.runAsync(c.flush);
    });

    testWidgets('si el sistema interrumpe el lápiz, lo escrito se queda', (tester) async {
      await pump(tester);
      await (await line(tester, 100)).cancel();
      expect(c.page.strokes, hasLength(1));
      await tester.runAsync(c.flush);
    });
  });

  test('acciones: cada herramienta recupera su color', () async {
    final tmp = Directory.systemTemp.createTempSync('inklus_pen_');
    final c = CanvasController(StorageService(baseDir: tmp))..setHapticEnabled(false);
    final p = PenPresetsController(persist: false)..activate(1, c);
    final blue = c.color;
    p.perform(PenAction.highlighter, c);
    expect(c.tool, ToolType.highlighter);
    expect(c.color, p.highlighter.color);
    p.perform(PenAction.previousTool, c);
    expect((c.tool, c.color), (ToolType.pen, blue));
    p.perform(PenAction.eraser, c);
    expect(c.tool, ToolType.eraser);
    p.perform(PenAction.eraser, c);
    expect((c.tool, c.color), (ToolType.pen, blue));
    p.perform(PenAction.nextPen, c);
    expect(p.activeSlot, 2);
    c.dispose();
    tmp.deleteSync(recursive: true);
  });

  for (final width in [400.0, 1280.0]) {
    testWidgets('pantalla «Lápiz» a $width: cabe y guarda la acción', (tester) async {
      tester.view
        ..physicalSize = Size(width, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pen = PenService(persist: false)..seen.add(PenButton.secondary);
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: kLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PenScreen(service: pen),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Botón principal'), findsOneWidget);
      expect(find.text('Segundo botón'), findsOneWidget);
      await tester.tap(find.byType(DropdownButton<PenAction>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deshacer').last);
      await tester.pumpAndSettle();
      expect(pen.actionsFor(PenButton.primary).click, PenAction.undo);
      expect(tester.takeException(), isNull);
    });
  }
}
